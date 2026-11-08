locals {
  # Types whose value is a host name and gets var.domain appended when it has no dot.
  dns_name_value_types = ["CNAME", "MX", "NS", "SRV"]

  dns_records = {
    for k, r in var.dns_records : k => merge(r, {
      fqdn = r.name == "@" ? var.domain : "${r.name}.${var.domain}"
      value = (contains(local.dns_name_value_types, r.type) && !strcontains(r.value, ".")
        ? "${r.value}.${var.domain}"
      : r.value)
    })
  }
}

resource "unifi_dns_record" "this" {
  for_each = local.dns_records

  name        = each.value.fqdn
  record_type = each.value.type
  value       = each.value.value
  ttl         = coalesce(each.value.ttl, var.dns_default_ttl)
  enabled     = each.value.enabled
  priority    = each.value.priority
  weight      = each.value.weight
  port        = each.value.port
}
