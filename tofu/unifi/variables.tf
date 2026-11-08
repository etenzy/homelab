variable "unifi_api_url" {
  description = "URL of the UniFi console, without a path."
  type        = string
  default     = "https://10.1.0.1"
}

variable "unifi_api_key" {
  description = "Local API key of the console. null: the provider reads UNIFI_API_KEY."
  type        = string
  default     = null
  sensitive   = true
}

variable "unifi_site" {
  description = "Site name (internal name, not the display name)."
  type        = string
  default     = "default"
}

variable "unifi_allow_insecure" {
  description = "Skip TLS verification (the UDM ships a self-signed certificate)."
  type        = bool
  default     = false
}

variable "domain" {
  description = "Domain appended to record names and to CNAME targets without a dot."
  type        = string
}

variable "dns_default_ttl" {
  description = "TTL for records that set none, as a Go duration."
  type        = string
  default     = "1h"
}

variable "dns_records" {
  description = <<-EOT
    Local DNS records, keyed by a stable name of your choice (the key is the resource
    address, so renaming it means re-import or a moved block). name is relative to
    var.domain ("@" for the domain itself). For CNAME, MX, NS and SRV a value without a
    dot gets var.domain appended as well.
  EOT
  type = map(object({
    name     = string
    type     = string
    value    = string
    ttl      = optional(string)
    enabled  = optional(bool)
    priority = optional(number)
    weight   = optional(number)
    port     = optional(number)
  }))
  default = {}

  validation {
    condition     = alltrue([for r in values(var.dns_records) : contains(["A", "AAAA", "CNAME", "MX", "TXT", "SRV", "PTR", "NS"], r.type)])
    error_message = "type must be one of A, AAAA, CNAME, MX, TXT, SRV, PTR, NS."
  }

  # The UDM allows only one CNAME per name ("cname-alias-overlap").
  validation {
    condition     = length([for r in values(var.dns_records) : r.name if r.type == "CNAME"]) == length(distinct([for r in values(var.dns_records) : r.name if r.type == "CNAME"]))
    error_message = "Only one CNAME per name."
  }
}

variable "dnat_rules" {
  description = <<-EOT
    Destination NAT rules, keyed by a stable name. in_network is the name of the UniFi
    network the traffic arrives on (looked up by name); in_interface takes a network ID
    instead. Fields follow unifi_nat; filters use the provider's filter_type values
    (NONE, ADDRESS_AND_PORT, FIREWALL_GROUPS, NETWORK_CONF).
    scripts/unifi-dnat-export.sh writes the existing rules of the console in this format.
  EOT
  type = map(object({
    description  = string
    in_network   = optional(string)
    in_interface = optional(string)
    protocol     = optional(string, "tcp_udp")
    ip_address   = string
    port         = optional(string)
    ip_version   = optional(string, "IPV4")
    enabled      = optional(bool)
    logging      = optional(bool)
    exclude      = optional(bool)
    destination_filter = optional(object({
      filter_type        = string
      address            = optional(string)
      port               = optional(string)
      invert_address     = optional(bool)
      invert_port        = optional(bool)
      network_conf_id    = optional(string)
      firewall_group_ids = optional(set(string))
    }))
    source_filter = optional(object({
      filter_type        = string
      address            = optional(string)
      port               = optional(string)
      invert_address     = optional(bool)
      invert_port        = optional(bool)
      network_conf_id    = optional(string)
      firewall_group_ids = optional(set(string))
    }))
  }))
  default = {}

  validation {
    condition     = length(values(var.dnat_rules)) == length(distinct([for r in values(var.dnat_rules) : r.description]))
    error_message = "Every DNAT rule needs a unique description."
  }

  validation {
    condition     = alltrue([for r in values(var.dnat_rules) : (r.in_network == null) != (r.in_interface == null)])
    error_message = "Set exactly one of in_network and in_interface per DNAT rule."
  }
}
