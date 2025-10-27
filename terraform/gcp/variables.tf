# VaultMesh PSI Swarm - GCP DR Variables

variable "gcp_project_id" {
  description = "GCP project ID for DR deployment"
  type        = string
}

variable "gcp_region" {
  description = "GCP region for DR deployment"
  type        = string
  default     = "us-west1"
}

variable "environment" {
  description = "Environment name (dev, staging, production)"
  type        = string
  
  validation {
    condition     = contains(["dev", "staging", "production"], var.environment)
    error_message = "Environment must be dev, staging, or production."
  }
}

variable "cost_center" {
  description = "Cost center for billing"
  type        = string
  default     = "engineering"
}

# Network Configuration
variable "vpc_cidr" {
  description = "CIDR block for VPC"
  type        = string
  default     = "10.1.0.0/16"
}

variable "pod_cidr" {
  description = "CIDR block for Kubernetes pods"
  type        = string
  default     = "10.2.0.0/16"
}

variable "service_cidr" {
  description = "CIDR block for Kubernetes services"
  type        = string
  default     = "10.3.0.0/16"
}

variable "master_ipv4_cidr_block" {
  description = "CIDR block for GKE master"
  type        = string
  default     = "172.16.0.0/28"
}

# Kubernetes Configuration
variable "kubernetes_version" {
  description = "Kubernetes version for GKE cluster"
  type        = string
  default     = "1.28"
}

# Vault Node Configuration
variable "vault_node_count" {
  description = "Initial number of Vault nodes"
  type        = number
  default     = 3
  
  validation {
    condition     = var.vault_node_count >= 3
    error_message = "Vault requires at least 3 nodes for HA (SOC2 requirement)."
  }
}

variable "vault_node_min_count" {
  description = "Minimum number of Vault nodes"
  type        = number
  default     = 3
}

variable "vault_node_max_count" {
  description = "Maximum number of Vault nodes"
  type        = number
  default     = 5
}

variable "vault_machine_type" {
  description = "Machine type for Vault nodes"
  type        = string
  default     = "n2-standard-4"
}

# PSI Compute Node Configuration
variable "psi_node_count" {
  description = "Initial number of PSI compute nodes"
  type        = number
  default     = 5
}

variable "psi_node_min_count" {
  description = "Minimum number of PSI compute nodes"
  type        = number
  default     = 3
}

variable "psi_node_max_count" {
  description = "Maximum number of PSI compute nodes"
  type        = number
  default     = 10
}

variable "psi_machine_type" {
  description = "Machine type for PSI compute nodes"
  type        = string
  default     = "c2-standard-8"
}

# Security Configuration
variable "enable_private_endpoint" {
  description = "Enable private endpoint for GKE cluster"
  type        = bool
  default     = true
}

variable "master_authorized_networks" {
  description = "CIDR blocks allowed to access GKE master"
  type = list(object({
    cidr_block   = string
    display_name = string
  }))
  default = []
}

# Compliance Configuration
variable "audit_log_retention_days" {
  description = "Number of days to retain audit logs (SOC2/PCI-DSS requirement)"
  type        = number
  default     = 365
  
  validation {
    condition     = var.audit_log_retention_days >= 365
    error_message = "PCI-DSS requires audit logs to be retained for at least 1 year."
  }
}

variable "backup_retention_days" {
  description = "Number of days to retain backups"
  type        = number
  default     = 90
}

# Disaster Recovery Configuration
variable "enable_cross_region_replication" {
  description = "Enable cross-region replication for DR"
  type        = bool
  default     = true
}

variable "primary_region" {
  description = "Primary AWS region for replication"
  type        = string
  default     = "us-east-1"
}

variable "rpo_minutes" {
  description = "Recovery Point Objective in minutes"
  type        = number
  default     = 15
  
  validation {
    condition     = var.rpo_minutes <= 60
    error_message = "RPO must be 60 minutes or less for compliance."
  }
}

variable "rto_minutes" {
  description = "Recovery Time Objective in minutes"
  type        = number
  default     = 30
  
  validation {
    condition     = var.rto_minutes <= 120
    error_message = "RTO must be 120 minutes or less for compliance."
  }
}
