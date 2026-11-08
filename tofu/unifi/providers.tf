# Local API key: UniFi Network > Integrations > Create API Key. The provider uses the
# internal API of the console (/proxy/network/...), the key works there as well.
# Pass it as TF_VAR_unifi_api_key or set UNIFI_API_KEY and leave the variable empty.
provider "unifi" {
  api_url        = var.unifi_api_url
  api_key        = var.unifi_api_key
  site           = var.unifi_site
  allow_insecure = var.unifi_allow_insecure
}
