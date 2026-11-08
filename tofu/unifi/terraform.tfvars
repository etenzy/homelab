# Homelab values for the UDM Pro Max. The API key does not belong here, see README.
unifi_api_url        = "https://10.1.0.1"
unifi_site           = "default"
unifi_allow_insecure = true # self-signed UDM certificate
domain               = "home.rdl.sh"

# Taken over from the Ansible inventory (host_vars/udm/vars.yml).
dns_records = {
  udm_a              = { name = "udm", type = "A", value = "10.1.0.1", ttl = "5m" }
  udm_aaaa           = { name = "udm", type = "AAAA", value = "fd00:10:1::1", ttl = "5m" }
  sun_a              = { name = "sun", type = "A", value = "10.1.0.2", ttl = "5m" }
  sun_aaaa           = { name = "sun", type = "AAAA", value = "fd00:10:1::2", ttl = "5m" }
  time_cname         = { name = "time", type = "CNAME", value = "sun", ttl = "5m" }
  blocky_cname       = { name = "blocky", type = "CNAME", value = "sun", ttl = "5m" }
  synology_a         = { name = "synology", type = "A", value = "10.73.10.2", ttl = "5m" }
  synology_aaaa      = { name = "synology", type = "AAAA", value = "fd00:10:73:10::2", ttl = "5m" }
  earth_a            = { name = "earth", type = "A", value = "10.73.10.3", ttl = "5m" }
  earth_aaaa         = { name = "earth", type = "AAAA", value = "fd00:10:73:10::3", ttl = "5m" }
  prometheus_cname   = { name = "prometheus", type = "CNAME", value = "earth", ttl = "5m" }
  alertmanager_cname = { name = "alertmanager", type = "CNAME", value = "earth", ttl = "5m" }
  grafana_cname      = { name = "grafana", type = "CNAME", value = "earth", ttl = "5m" }
  jellyfin_cname     = { name = "jellyfin", type = "CNAME", value = "earth", ttl = "5m" }
  seerr_cname        = { name = "seerr", type = "CNAME", value = "earth", ttl = "5m" }
}

# DNAT rules (e.g. the Blocky port 53 redirect). Take network names and fields from the
# existing rules in the UI first, then import them (README) before the first apply.
# Written by scripts/unifi-dnat-export.sh on 2026-11-08T12:00:08Z. Keys can be renamed before the first import.
dnat_rules = {
  intercept_dns_53_vlan_30_ipv4 = {
    description = "Intercept DNS-53 VLAN-30 IPv4"
    in_network  = "Private"
    protocol    = "tcp_udp"
    ip_address  = "10.1.0.2"
    ip_version  = "IPV4"
    enabled     = true
    logging     = true
    exclude     = false
    destination_filter = {
      filter_type    = "ADDRESS_AND_PORT"
      address        = "10.1.0.2"
      port           = "53"
      invert_address = true
      invert_port    = false
    }
  }
  intercept_dns_53_vlan_30_ipv6 = {
    description = "Intercept DNS-53 VLAN-30 IPv6"
    in_network  = "Private"
    protocol    = "tcp_udp"
    ip_address  = "fd00:10:1::2"
    ip_version  = "IPV6"
    enabled     = true
    logging     = true
    exclude     = false
    destination_filter = {
      filter_type    = "ADDRESS_AND_PORT"
      address        = "fd00:10:1::2"
      port           = "53"
      invert_address = true
      invert_port    = false
    }
  }
  intercept_dns_53_vlan_40_ipv4 = {
    description = "Intercept DNS-53 VLAN-40 IPv4"
    in_network  = "IoT"
    protocol    = "tcp_udp"
    ip_address  = "10.1.0.2"
    ip_version  = "IPV4"
    enabled     = true
    logging     = true
    exclude     = false
    destination_filter = {
      filter_type    = "ADDRESS_AND_PORT"
      address        = "10.1.0.2"
      port           = "53"
      invert_address = true
      invert_port    = false
    }
  }
  intercept_dns_53_vlan_40_ipv6 = {
    description = "Intercept DNS-53 VLAN-40 IPv6"
    in_network  = "IoT"
    protocol    = "tcp_udp"
    ip_address  = "fd00:10:1::2"
    ip_version  = "IPV6"
    enabled     = true
    logging     = true
    exclude     = false
    destination_filter = {
      filter_type    = "ADDRESS_AND_PORT"
      address        = "fd00:10:1::2"
      port           = "53"
      invert_address = true
      invert_port    = false
    }
  }
  intercept_dns_53_vlan_50_ipv4 = {
    description = "Intercept DNS-53 VLAN-50 IPv4"
    in_network  = "Media"
    protocol    = "tcp_udp"
    ip_address  = "10.1.0.2"
    ip_version  = "IPV4"
    enabled     = true
    logging     = true
    exclude     = false
    destination_filter = {
      filter_type    = "ADDRESS_AND_PORT"
      address        = "10.1.0.2"
      port           = "53"
      invert_address = true
      invert_port    = false
    }
  }
  intercept_dns_53_vlan_50_ipv6 = {
    description = "Intercept DNS-53 VLAN-50 IPv6"
    in_network  = "Media"
    protocol    = "tcp_udp"
    ip_address  = "fd00:10:1::2"
    ip_version  = "IPV6"
    enabled     = true
    logging     = true
    exclude     = false
    destination_filter = {
      filter_type    = "ADDRESS_AND_PORT"
      address        = "fd00:10:1::2"
      port           = "53"
      invert_address = true
      invert_port    = false
    }
  }
  intercept_ntp_vlan_30_ipv4 = {
    description = "Intercept NTP VLAN-30 IPv4"
    in_network  = "Private"
    protocol    = "tcp_udp"
    ip_address  = "10.1.0.2"
    ip_version  = "IPV4"
    enabled     = true
    logging     = true
    exclude     = false
    destination_filter = {
      filter_type    = "ADDRESS_AND_PORT"
      address        = "10.1.0.2"
      port           = "123"
      invert_address = true
      invert_port    = false
    }
  }
  intercept_ntp_vlan_30_ipv6 = {
    description = "Intercept NTP VLAN-30 IPv6"
    in_network  = "Private"
    protocol    = "tcp_udp"
    ip_address  = "fd00:10:1::2"
    ip_version  = "IPV6"
    enabled     = true
    logging     = true
    exclude     = false
    destination_filter = {
      filter_type    = "ADDRESS_AND_PORT"
      address        = "fd00:10:1::2"
      port           = "123"
      invert_address = true
      invert_port    = false
    }
  }
  intercept_ntp_vlan_40_ipv4 = {
    description = "Intercept NTP VLAN-40 IPv4"
    in_network  = "IoT"
    protocol    = "tcp_udp"
    ip_address  = "10.1.0.2"
    ip_version  = "IPV4"
    enabled     = true
    logging     = true
    exclude     = false
    destination_filter = {
      filter_type    = "ADDRESS_AND_PORT"
      address        = "10.1.0.2"
      port           = "123"
      invert_address = true
      invert_port    = false
    }
  }
  intercept_ntp_vlan_40_ipv6 = {
    description = "Intercept NTP VLAN-40 IPv6"
    in_network  = "IoT"
    protocol    = "tcp_udp"
    ip_address  = "fd00:10:1::2"
    ip_version  = "IPV6"
    enabled     = true
    logging     = true
    exclude     = false
    destination_filter = {
      filter_type    = "ADDRESS_AND_PORT"
      address        = "fd00:10:1::2"
      port           = "123"
      invert_address = true
      invert_port    = false
    }
  }
  intercept_ntp_vlan_50_ipv4 = {
    description = "Intercept NTP VLAN-50 IPv4"
    in_network  = "Media"
    protocol    = "tcp_udp"
    ip_address  = "10.1.0.2"
    ip_version  = "IPV4"
    enabled     = true
    logging     = true
    exclude     = false
    destination_filter = {
      filter_type    = "ADDRESS_AND_PORT"
      address        = "10.1.0.2"
      port           = "123"
      invert_address = true
      invert_port    = false
    }
  }
  intercept_ntp_vlan_50_ipv6 = {
    description = "Intercept NTP VLAN-50 IPv6"
    in_network  = "Media"
    protocol    = "tcp_udp"
    ip_address  = "fd00:10:1::2"
    ip_version  = "IPV6"
    enabled     = true
    logging     = true
    exclude     = false
    destination_filter = {
      filter_type    = "ADDRESS_AND_PORT"
      address        = "fd00:10:1::2"
      port           = "123"
      invert_address = true
      invert_port    = false
    }
  }
}
