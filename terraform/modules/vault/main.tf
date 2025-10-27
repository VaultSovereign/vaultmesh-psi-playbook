# Vault Module Placeholder
# Full implementation would include Vault Helm deployment via Terraform

variable "cluster_name" { type = string }
variable "namespace" { type = string }
variable "ha_enabled" { type = bool }
variable "replicas" { type = number }
variable "license_secret" { type = string }
variable "storage_type" { type = string }
variable "storage_size" { type = string }
variable "tls_enabled" { type = bool }
variable "tls_secret_name" { type = string }
variable "audit_enabled" { type = bool }
variable "audit_path" { type = string }
variable "auto_unseal" { type = any }

# Placeholder output
output "vault_endpoint" { value = "https://vault.${var.namespace}.svc.cluster.local:8200" }
