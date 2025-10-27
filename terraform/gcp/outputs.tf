# VaultMesh PSI Swarm - GCP DR Outputs

output "project_id" {
  description = "GCP project ID"
  value       = var.gcp_project_id
}

output "region" {
  description = "GCP region"
  value       = var.gcp_region
}

output "network_name" {
  description = "VPC network name"
  value       = google_compute_network.vpc.name
}

output "network_id" {
  description = "VPC network ID"
  value       = google_compute_network.vpc.id
}

output "subnet_name" {
  description = "Subnet name"
  value       = google_compute_subnetwork.private.name
}

output "gke_cluster_name" {
  description = "GKE cluster name"
  value       = module.gke.cluster_name
}

output "gke_cluster_endpoint" {
  description = "GKE cluster endpoint"
  value       = module.gke.cluster_endpoint
  sensitive   = true
}

output "gke_cluster_ca_certificate" {
  description = "GKE cluster CA certificate"
  value       = module.gke.cluster_ca_certificate
  sensitive   = true
}

output "vault_kms_key_id" {
  description = "Cloud KMS key ID for Vault auto-unseal"
  value       = google_kms_crypto_key.vault_unseal.id
}

output "data_encryption_key_id" {
  description = "Cloud KMS key ID for data encryption"
  value       = google_kms_crypto_key.data_encryption.id
}

output "backup_bucket_name" {
  description = "Cloud Storage bucket name for backups"
  value       = google_storage_bucket.backups.name
}

output "access_logs_bucket_name" {
  description = "Cloud Storage bucket name for access logs"
  value       = google_storage_bucket.access_logs.name
}

output "kubeconfig_command" {
  description = "Command to update kubeconfig"
  value       = "gcloud container clusters get-credentials ${module.gke.cluster_name} --region ${var.gcp_region} --project ${var.gcp_project_id}"
}

# Compliance outputs
output "compliance_labels" {
  description = "Compliance labels applied to resources"
  value       = local.common_labels
}

output "dr_configuration" {
  description = "DR configuration details for compliance reporting"
  value = {
    deployment_type               = "disaster-recovery"
    rpo_minutes                   = var.rpo_minutes
    rto_minutes                   = var.rto_minutes
    cross_region_replication      = var.enable_cross_region_replication
    primary_region                = var.primary_region
    dr_region                     = var.gcp_region
    backup_retention_days         = var.backup_retention_days
    audit_retention_days          = var.audit_log_retention_days
  }
}

output "security_configuration" {
  description = "Security configuration details for compliance reporting"
  value = {
    private_cluster               = true
    private_endpoint_enabled      = var.enable_private_endpoint
    network_policy_enabled        = true
    binary_authorization_enabled  = true
    shielded_nodes_enabled        = true
    workload_identity_enabled     = true
    kms_encryption_enabled        = true
    kms_key_rotation_enabled      = true
  }
}
