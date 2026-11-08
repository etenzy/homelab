#!/usr/bin/env bash
# Reads the DNAT rules of the UniFi console and writes them as dnat_rules into
# tofu/unifi/terraform.tfvars (the existing dnat_rules block is replaced, everything else in
# the file stays). Predefined and hidden rules are skipped. Afterwards run
# scripts/unifi-import.sh so the rules are adopted instead of created a second time.
#
# Usage (from the repo root, after "tofu -chdir=tofu/unifi init"):
#   UNIFI_API_KEY=... scripts/unifi-dnat-export.sh [--print] [--insecure]
#     --print     only print the block, do not touch terraform.tfvars
#     --insecure  skip TLS verification (otherwise follows unifi_allow_insecure)
# The previous file is kept as terraform.tfvars.bak. Needs: tofu, curl, jq.
set -euo pipefail

stack="$(cd "$(dirname "$0")/../tofu/unifi" && pwd)"
tfvars="$stack/terraform.tfvars"
tf="${TF:-tofu}"
print_only=false
insecure=false
for arg in "$@"; do
  case "$arg" in
    --print) print_only=true ;;
    --insecure) insecure=true ;;
    *) echo "unknown argument: $arg" >&2; exit 64 ;;
  esac
done

: "${UNIFI_API_KEY:?set UNIFI_API_KEY}"
eval_tf() { echo "$1" | "$tf" -chdir="$stack" console; }

url="$(eval_tf 'var.unifi_api_url' | tr -d '"')"
site="$(eval_tf 'var.unifi_site' | tr -d '"')"
curl_opts=(--silent --show-error --fail)
if $insecure || [[ "$(eval_tf 'var.unifi_allow_insecure')" == "true" ]]; then
  curl_opts+=(--insecure)
fi
api() { curl "${curl_opts[@]}" -H "X-API-KEY: ${UNIFI_API_KEY}" -H 'Accept: application/json' "${url%/}/proxy/network/$1"; }

nat="$(api "v2/api/site/${site}/nat" | jq 'if type == "array" then . else .data end')"
networks="$(api "api/s/${site}/rest/networkconf" | jq '[.data[] | {key: ._id, value: .name}] | from_entries')"

# HCL from the API objects. Strings are JSON-quoted (valid HCL) with ${ and %{ escaped;
# empty values are left out so the provider keeps the controller's value.
block="$(jq -r --argjson nets "$networks" '
  def s: tojson | gsub("\\$\\{"; "$${") | gsub("%\\{"; "%%{");
  def slug: ascii_downcase | gsub("[^a-z0-9]+"; "_") | gsub("^_+|_+$"; "") | if . == "" then "rule" else . end
            | if test("^[0-9]") then "r_" + . else . end;
  def present: . != null and . != "" and . != [];
  # Note: // treats false like null, so enabled is defaulted explicitly.
  # A filter of type NONE reads back as no filter, writing it would plan a change.
  def filter($name; $f):
    if ($f | present) and ($f.filter_type | present) and $f.filter_type != "NONE" then
      ["    \($name) = {", "      filter_type = \($f.filter_type | s)"]
      + (if ($f.address | present) then ["      address = \($f.address | s)"] else [] end)
      + (if ($f.port | present) then ["      port = \($f.port | s)"] else [] end)
      + ["      invert_address = \($f.invert_address // false)", "      invert_port = \($f.invert_port // false)"]
      + (if ($f.network_conf_id | present) then ["      network_conf_id = \($f.network_conf_id | s)"] else [] end)
      + (if ($f.firewall_group_ids | present) then ["      firewall_group_ids = \($f.firewall_group_ids | tojson)"] else [] end)
      + ["    }"]
    else [] end;

  [ .[] | select(.type == "DNAT" and (.is_predefined // false) == false and (.attr_hidden // false) == false) ]
  | sort_by(.rule_index // 0)
  | reduce .[] as $r ({seen: {}, out: []};
      ($r.description // "" | slug) as $base
      | (.seen[$base] // 0) as $n
      | .seen[$base] = $n + 1
      | .out += [{key: (if $n == 0 then $base else "\($base)_\($n + 1)" end), r: $r}])
  | .out
  | (["# Written by scripts/unifi-dnat-export.sh on \(now | todate). Keys can be renamed before the first import.",
      "dnat_rules = {"]
     + [ .[] | .key as $k | .r as $r
         | ["  \($k) = {", "    description = \($r.description // "" | s)"]
           + (if ($r.in_interface | present) and ($nets[$r.in_interface] | present)
                then ["    in_network = \($nets[$r.in_interface] | s)"]
                else ["    in_interface = \($r.in_interface // "" | s)"] end)
           + (if ($r.protocol | present) then ["    protocol = \($r.protocol | s)"] else [] end)
           + ["    ip_address = \($r.ip_address // "" | s)"]
           + (if ($r.port | present) then ["    port = \($r.port | s)"] else [] end)
           + (if ($r.ip_version | present) then ["    ip_version = \($r.ip_version | s)"] else [] end)
           + ["    enabled = \(if $r.enabled == null then true else $r.enabled end)", "    logging = \($r.logging // false)", "    exclude = \($r.exclude // false)"]
           + filter("destination_filter"; $r.destination_filter)
           + filter("source_filter"; $r.source_filter)
           + ["  }"]
         | .[] ]
     + ["}"])
  | .[]
' <<<"$nat")"

count="$(jq '[.[] | select(.type == "DNAT" and (.is_predefined // false) == false and (.attr_hidden // false) == false)] | length' <<<"$nat")"

if $print_only; then
  printf '%s\n' "$block" | "$tf" fmt -
  exit 0
fi

# Replace from the line "dnat_rules = {" (and a directly preceding comment written by this
# script) up to the next line that is just "}". Without such a block it is appended.
cp "$tfvars" "$tfvars.bak"
# The block goes in through the environment: awk -v would interpret backslash escapes.
new="$(BLOCK="$block" awk '
  BEGIN { block = ENVIRON["BLOCK"]; done = 0; skip = 0; held = "" }
  skip { if ($0 == "}") { skip = 0 }; next }
  /^# Written by scripts\/unifi-dnat-export\.sh/ { held = $0; next }
  /^dnat_rules[ \t]*=[ \t]*\{/ && !done {
    print block; done = 1; held = ""
    if ($0 !~ /\}[ \t]*$/) skip = 1
    next
  }
  { if (held != "") { print held; held = "" } print }
  END { if (!done) { print ""; print block } }
' "$tfvars.bak")"
printf '%s\n' "$new" | "$tf" fmt - >"$tfvars"

echo "Wrote $count DNAT rules to $tfvars (previous version: $tfvars.bak)." >&2
echo "Next: scripts/unifi-import.sh, then tofu -chdir=tofu/unifi plan" >&2
