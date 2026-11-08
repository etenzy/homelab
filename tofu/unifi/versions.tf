terraform {
  # OpenTofu (tested with 1.13) or Terraform; the provider is addressed with its full
  # registry.terraform.io source so both resolve the same build.
  required_version = ">= 1.10.0"

  required_providers {
    unifi = {
      source  = "registry.terraform.io/ubiquiti-community/unifi"
      version = "~> 0.65.0"
    }
  }
}
