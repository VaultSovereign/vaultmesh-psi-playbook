# VaultMesh PSI Swarm - AWS Variables

variable "aws_region" {
  description = "AWS region for primary deployment"
  type        = string
  default     = "us-east-1"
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

# VPC Configuration
variable "vpc_cidr" {
  description = "CIDR block for VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "availability_zones" {
  description = "Availability zones for multi-AZ deployment"
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b", "us-east-1c"]
}

# Kubernetes Configuration
variable "kubernetes_version" {
  description = "Kubernetes version for EKS cluster"
  type        = string
  default     = "1.28"
}

# Vault Node Configuration
variable "vault_node_count" {
  description = "Desired number of Vault nodes"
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

variable "vault_instance_types" {
  description = "Instance types for Vault nodes"
  type        = list(string)
  default     = ["m5.xlarge", "m5a.xlarge"]
}

# PSI Compute Node Configuration
variable "psi_node_count" {
  description = "Desired number of PSI compute nodes"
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

variable "psi_instance_types" {
  description = "Instance types for PSI compute nodes"
  type        = list(string)
  default     = ["c5.2xlarge", "c5a.2xlarge"]
}

# Vault Configuration
variable "vault_namespace" {
  description = "Kubernetes namespace for Vault"
  type        = string
  default     = "vault"
}

variable "vault_replicas" {
  description = "Number of Vault replicas for HA"
  type        = number
  default     = 3
}

variable "vault_storage_size" {
  description = "Storage size for Vault Raft backend (GB)"
  type        = string
  default     = "50Gi"
}

variable "vault_license_secret" {
  description = "Kubernetes secret name containing Vault Enterprise license"
  type        = string
  default     = "vault-enterprise-license"
}

variable "vault_tls_secret" {
  description = "Kubernetes secret name containing Vault TLS certificates"
  type        = string
  default     = "vault-tls"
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

# Backup Configuration
variable "backup_retention_days" {
  description = "Number of days to retain backups"
  type        = number
  default     = 90
}

# Sentinel Policy Configuration
variable "enforce_cost_limits" {
  description = "Enable Sentinel cost limit enforcement"
  type        = bool
  default     = true
}

variable "max_monthly_cost" {
  description = "Maximum monthly cost threshold (USD)"
  type        = number
  default     = 10000
}

# Network Security
variable "allowed_cidr_blocks" {
  description = "CIDR blocks allowed to access the cluster"
  type        = list(string)
  default     = []
}

variable "enable_private_endpoint" {
  description = "Enable private endpoint for EKS cluster"
  type        = bool
  default     = true
}

variable "enable_public_endpoint" {
  description = "Enable public endpoint for EKS cluster"
  type        = bool
  default     = false
  
  validation {
    condition     = !var.enable_public_endpoint || length(var.allowed_cidr_blocks) > 0
    error_message = "Public endpoint requires allowed_cidr_blocks to be specified (PCI-DSS requirement)."
  }
}
