# VaultMesh PSI Swarm - GCP Disaster Recovery Region
# Production-grade DR infrastructure for SOC2/PCI-DSS compliance

terraform {
  required_version = ">= 1.5.0"
  
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 5.0"
    }
    google-beta = {
      source  = "hashicorp/google-beta"
      version = "~> 5.0"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.23"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 2.11"
    }
  }

  backend "gcs" {
    bucket  = "vaultmesh-psi-terraform-state-dr"
    prefix  = "gcp/dr/terraform.tfstate"
    
    # SOC2 Requirement: Enable versioning for state files
    versioning = true
  }
}

provider "google" {
  project = var.gcp_project_id
  region  = var.gcp_region
  
  default_labels = {
    environment      = var.environment
    project          = "vaultmesh-psi-swarm"
    managed_by       = "terraform"
    cost_center      = var.cost_center
    compliance_level = "soc2-pci-dss"
    data_class       = "confidential"
    deployment_type  = "disaster-recovery"
  }
}

provider "google-beta" {
  project = var.gcp_project_id
  region  = var.gcp_region
}

# VPC Network for network isolation (PCI-DSS requirement)
resource "google_compute_network" "vpc" {
  name                    = "${var.environment}-vaultmesh-psi-dr"
  auto_create_subnetworks = false
  routing_mode            = "REGIONAL"
  
  # Enable VPC Flow Logs for SOC2 compliance
  depends_on = [google_project_service.compute]
}

resource "google_compute_subnetwork" "private" {
  name          = "${var.environment}-vaultmesh-psi-private-dr"
  ip_cidr_range = var.vpc_cidr
  region        = var.gcp_region
  network       = google_compute_network.vpc.id
  
  # Secondary IP ranges for GKE pods and services
  secondary_ip_range {
    range_name    = "pods"
    ip_cidr_range = var.pod_cidr
  }
  
  secondary_ip_range {
    range_name    = "services"
    ip_cidr_range = var.service_cidr
  }
  
  # Enable VPC Flow Logs (SOC2 requirement)
  log_config {
    aggregation_interval = "INTERVAL_5_SEC"
    flow_sampling        = 0.5
    metadata             = "INCLUDE_ALL_METADATA"
  }
  
  # Enable private Google access
  private_ip_google_access = true
}

# Enable required APIs
resource "google_project_service" "compute" {
  service            = "compute.googleapis.com"
  disable_on_destroy = false
}

resource "google_project_service" "container" {
  service            = "container.googleapis.com"
  disable_on_destroy = false
}

resource "google_project_service" "cloudkms" {
  service            = "cloudkms.googleapis.com"
  disable_on_destroy = false
}

# GKE Cluster for VaultMesh PSI Swarm DR
module "gke" {
  source = "../modules/gke"

  project_id         = var.gcp_project_id
  cluster_name       = "${var.environment}-vaultmesh-psi-dr"
  region             = var.gcp_region
  kubernetes_version = var.kubernetes_version
  
  network    = google_compute_network.vpc.name
  subnetwork = google_compute_subnetwork.private.name
  
  # IP ranges
  pods_range_name     = "pods"
  services_range_name = "services"
  
  # Private cluster (PCI-DSS requirement)
  enable_private_nodes    = true
  enable_private_endpoint = var.enable_private_endpoint
  master_ipv4_cidr_block  = var.master_ipv4_cidr_block
  
  # Authorized networks for master access
  master_authorized_networks = var.master_authorized_networks
  
  # Node pools
  node_pools = {
    vault_nodes = {
      machine_type   = var.vault_machine_type
      disk_size_gb   = 100
      disk_type      = "pd-ssd"
      min_count      = var.vault_node_min_count
      max_count      = var.vault_node_max_count
      initial_count  = var.vault_node_count
      
      labels = {
        role = "vault"
        tier = "control-plane"
      }
      
      taints = [{
        key    = "vault"
        value  = "true"
        effect = "NO_SCHEDULE"
      }]
      
      # Enable auto-repair and auto-upgrade for HA
      auto_repair  = true
      auto_upgrade = true
    }
    
    psi_nodes = {
      machine_type   = var.psi_machine_type
      disk_size_gb   = 200
      disk_type      = "pd-ssd"
      min_count      = var.psi_node_min_count
      max_count      = var.psi_node_max_count
      initial_count  = var.psi_node_count
      
      labels = {
        role = "psi-compute"
        tier = "workload"
      }
      
      auto_repair  = true
      auto_upgrade = true
    }
  }
  
  # Enable workload identity (security best practice)
  workload_identity_enabled = true
  
  # Enable Shielded GKE nodes (SOC2 requirement)
  enable_shielded_nodes = true
  
  # Enable binary authorization (PCI-DSS best practice)
  enable_binary_authorization = true
  
  # Logging and monitoring (SOC2 requirement)
  logging_service    = "logging.googleapis.com/kubernetes"
  monitoring_service = "monitoring.googleapis.com/kubernetes"
  
  # Enable network policy (PCI-DSS requirement)
  network_policy_enabled = true
  
  depends_on = [
    google_project_service.container,
    google_compute_subnetwork.private
  ]
}

# Cloud KMS for Vault auto-unseal
resource "google_kms_key_ring" "vault" {
  name     = "${var.environment}-vaultmesh-vault-dr"
  location = var.gcp_region
  
  depends_on = [google_project_service.cloudkms]
}

resource "google_kms_crypto_key" "vault_unseal" {
  name     = "vault-unseal"
  key_ring = google_kms_key_ring.vault.id
  
  # Enable key rotation (SOC2 requirement)
  rotation_period = "7776000s" # 90 days
  
  lifecycle {
    prevent_destroy = true
  }
}

# Cloud KMS for data encryption
resource "google_kms_crypto_key" "data_encryption" {
  name     = "data-encryption"
  key_ring = google_kms_key_ring.vault.id
  
  rotation_period = "7776000s" # 90 days
  
  lifecycle {
    prevent_destroy = true
  }
}

# Cloud Storage bucket for backups
resource "google_storage_bucket" "backups" {
  name          = "${var.gcp_project_id}-vaultmesh-psi-backups-dr"
  location      = var.gcp_region
  force_destroy = false
  
  # Enable versioning (SOC2 requirement)
  versioning {
    enabled = true
  }
  
  # Encryption at rest (PCI-DSS requirement)
  encryption {
    default_kms_key_name = google_kms_crypto_key.data_encryption.id
  }
  
  # Lifecycle rules for compliance
  lifecycle_rule {
    condition {
      age = var.backup_retention_days
    }
    action {
      type = "Delete"
    }
  }
  
  # Uniform bucket-level access (security best practice)
  uniform_bucket_level_access = true
  
  # Enable access logs
  logging {
    log_bucket = google_storage_bucket.access_logs.name
  }
}

resource "google_storage_bucket" "access_logs" {
  name          = "${var.gcp_project_id}-vaultmesh-psi-access-logs-dr"
  location      = var.gcp_region
  force_destroy = false
  
  lifecycle_rule {
    condition {
      age = var.audit_log_retention_days
    }
    action {
      type = "Delete"
    }
  }
  
  uniform_bucket_level_access = true
}

locals {
  common_labels = {
    environment      = var.environment
    project          = "vaultmesh-psi-swarm"
    managed_by       = "terraform"
    cost_center      = var.cost_center
    compliance_level = "soc2-pci-dss"
    deployment_type  = "disaster-recovery"
  }
}
