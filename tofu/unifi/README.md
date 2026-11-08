# UniFi (UDM) mit OpenTofu

Lokale DNS-Einträge und DNAT-Regeln der UDM Pro Max als Code, mit dem Provider
[`ubiquiti-community/unifi`](https://registry.terraform.io/providers/ubiquiti-community/unifi).
Läuft mit OpenTofu oder Terraform vom MacBook aus, auf der UDM wird nichts per SSH geändert.

## Versionen (geprüft am 2026-11-08)

| Komponente | Version | Quelle |
|---|---|---|
| Provider `ubiquiti-community/unifi` | 0.65.0 (2026-11-01), go-unifi 1.43.2 | GitHub-Tags / CHANGELOG |
| OpenTofu | 1.13.9 | GitHub-Tags |

Der Provider spricht die interne API der UDM (`/proxy/network/api/...` und `/v2/api/...`), nicht
die offizielle Integration API. Dafür kann er auch NAT, was die Integration API nicht kann.
Mit einem UniFi-Network-Update kann sich die interne API ändern, dann hilft meist ein neuer
Provider-Release.

## Dateien

| Datei | Inhalt |
|---|---|
| `versions.tf`, `providers.tf` | Provider und Verbindung |
| `variables.tf` | Schema für `dns_records` und `dnat_rules` mit Prüfungen |
| `dns.tf`, `nat.tf` | `unifi_dns_record` und `unifi_nat` per `for_each` |
| `terraform.tfvars` | Werte fürs Homelab (die 15 DNS-Einträge aus dem Ansible-Inventory) |
| `../../scripts/unifi-import.sh` | erzeugt `imports.tf` für Einträge, die es auf der UDM schon gibt |
| `../../scripts/unifi-dnat-export.sh` | schreibt die DNAT-Regeln der UDM als `dnat_rules` in `terraform.tfvars` |

## Einrichten

1. API-Key: UniFi Network > Integrations > Create API Key (lokaler Key). Er kommt nicht in
   Dateien, sondern in den macOS-Schlüsselbund. Die `.envrc` im Repo-Root lädt ihn per
   [direnv](https://direnv.net) als `UNIFI_API_KEY`:
   ```bash
   security add-generic-password -a "$USER" -s unifi-api-key -w   # einmalig, fragt nach dem Key
   brew install direnv            # Hook in ~/.config/fish/config.fish: direnv hook fish | source
   direnv allow                   # im Repo-Root, nach jeder Änderung an .envrc erneut
   ```
2. Initialisieren:
   ```bash
   brew install opentofu jq
   tofu -chdir=tofu/unifi init
   ```
   `.terraform.lock.hcl` danach committen.

## Bestehende Einträge übernehmen (einmalig)

Die DNS-Einträge stehen schon auf der UDM. Ohne Import würde OpenTofu sie doppelt anlegen.

```bash
scripts/unifi-import.sh                 # TLS-Prüfung wie unifi_allow_insecure, --insecure erzwingt sie aus
tofu -chdir=tofu/unifi plan
```

Das Skript ordnet DNS-Einträge über Name, Typ und Wert zu (CNAME nur über Name und Typ, die UDM
erlaubt einen CNAME pro Name) und DNAT-Regeln über die `description`. Was auf der UDM existiert,
aber nicht in `terraform.tfvars` steht, listet es nur auf. Solche Einträge entweder in
`terraform.tfvars` aufnehmen und das Skript erneut laufen lassen, oder in der UI löschen.

Im ersten Plan zeigen importierte Einträge `ttl = "5m0s" -> "5m"`. Das ist nur die Schreibweise
und einmalig. Danach `tofu -chdir=tofu/unifi apply` und `imports.tf` löschen (ist in `.gitignore`).

## Täglicher Gebrauch

```bash
tofu -chdir=tofu/unifi plan
tofu -chdir=tofu/unifi apply
```

**DNS-Einträge** in `terraform.tfvars` unter `dns_records`. Der Schlüssel (`sun_a`) ist die
Adresse im State. Wer ihn umbenennt, braucht einen `moved`-Block, sonst wird der Eintrag neu
angelegt. `name` ist relativ zu `domain` (`@` für die Domain selbst). Bei CNAME, MX, NS und SRV
bekommt ein Wert ohne Punkt die Domain angehängt (`value = "sun"` → `sun.home.rdl.sh`).
`ttl` als Go-Dauer (`5m`, `1h`), Standard `dns_default_ttl` (1h).

**DNAT-Regeln** unter `dnat_rules`. Die bestehenden Regeln holt das Export-Skript von der UDM:

```bash
scripts/unifi-dnat-export.sh --print    # nur anzeigen
scripts/unifi-dnat-export.sh            # dnat_rules in terraform.tfvars ersetzen
scripts/unifi-import.sh                 # danach importieren
tofu -chdir=tofu/unifi plan             # sollte nur Importe zeigen
```

Das Skript ersetzt nur den Block `dnat_rules = { ... }`, der Rest der Datei bleibt. Die vorige
Fassung liegt danach in `terraform.tfvars.bak` (in `.gitignore`). Vordefinierte und versteckte
Regeln lässt es aus. Die Schlüssel bildet es aus der `description` (`DNS to Blocky (Private)` →
`dns_to_blocky_private`), umbenennen geht bis zum ersten Import gefahrlos. `in_network` ist der
Name des UniFi-Netzes, die ID sucht OpenTofu selbst. Findet das Skript das Netz nicht, schreibt
es die ID als `in_interface`. Die `description` muss eindeutig sein, sonst lehnt der Stack die
Werte ab.

Was nicht in `terraform.tfvars` steht und nicht importiert wurde, fasst OpenTofu nicht an. Ein
Eintrag, der aus `terraform.tfvars` entfernt wird, wird beim nächsten `apply` gelöscht.

## State

Lokal in `terraform.tfstate`, per `.gitignore` nicht im Repo. Er enthält keine Secrets, aber
ohne ihn müssen alle Einträge neu importiert werden (`scripts/unifi-import.sh` erledigt das).
Wer ihn ins Repo legen will, kann die State-Verschlüsselung von OpenTofu nutzen.

## Geprüft

`tofu fmt`, `tofu validate` sowie Import, `apply` und ein zweiter `plan` ohne Änderungen gegen
eine nachgebaute API (Provider 0.65.0 aus dem Quellcode gebaut). Gegen die echte UDM lief es
noch nicht.
