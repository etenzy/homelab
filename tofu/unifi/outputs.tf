output "dns_records" {
  description = "Managed DNS records (name -> type and value)."
  value       = { for k, r in unifi_dns_record.this : k => "${r.name} ${r.record_type} ${r.value}" }
}

output "dnat_rules" {
  description = "Managed DNAT rules (key -> ID)."
  value       = { for k, r in unifi_nat.dnat : k => r.id }
}
