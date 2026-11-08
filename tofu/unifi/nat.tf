data "unifi_network" "dnat_in" {
  for_each = toset([for r in values(var.dnat_rules) : r.in_network if r.in_network != null])

  name = each.key
}

resource "unifi_nat" "dnat" {
  for_each = var.dnat_rules

  type               = "DNAT"
  description        = each.value.description
  in_interface       = each.value.in_network != null ? data.unifi_network.dnat_in[each.value.in_network].id : each.value.in_interface
  protocol           = each.value.protocol
  ip_address         = each.value.ip_address
  port               = each.value.port
  ip_version         = each.value.ip_version
  enabled            = each.value.enabled
  logging            = each.value.logging
  exclude            = each.value.exclude
  destination_filter = each.value.destination_filter
  source_filter      = each.value.source_filter
}
