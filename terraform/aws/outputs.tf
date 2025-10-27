# VaultMesh PSI Swarm - AWS Outputs

output "vpc_id" {
  description = "VPC ID"
  value       = module.vpc.vpc_id
}

output "vpc_cidr" {
  description = "VPC CIDR block"
  value       = module.vpc.vpc_cidr
}

output "private_subnet_ids" {
  description = "Private subnet IDs"
  value       = module.vpc.private_subnet_ids
}

output "public_subnet_ids" {
  description = "Public subnet IDs"
  value       = module.vpc.public_subnet_ids
}

output "eks_cluster_id" {
  description = "EKS cluster ID"
  value       = module.eks.cluster_id
}

output "eks_cluster_endpoint" {
  description = "EKS cluster endpoint"
  value       = module.eks.cluster_endpoint
  sensitive   = true
}

output "eks_cluster_certificate_authority" {
  description = "EKS cluster certificate authority data"
  value       = module.eks.cluster_certificate_authority_data
  sensitive   = true
}

output "eks_cluster_name" {
  description = "EKS cluster name"
  value       = module.eks.cluster_name
}

output "eks_cluster_security_group_id" {
  description = "EKS cluster security group ID"
  value       = module.eks.cluster_security_group_id
}

output "vault_kms_key_id" {
  description = "KMS key ID for Vault auto-unseal"
  value       = aws_kms_key.vault_unseal.id
}

output "vault_kms_key_arn" {
  description = "KMS key ARN for Vault auto-unseal"
  value       = aws_kms_key.vault_unseal.arn
}

output "logs_kms_key_arn" {
  description = "KMS key ARN for CloudWatch logs encryption"
  value       = aws_kms_key.logs_encryption.arn
}

output "vault_audit_log_group" {
  description = "CloudWatch log group for Vault audit logs"
  value       = aws_cloudwatch_log_group.vault_audit.name
}

output "kubeconfig_command" {
  description = "Command to update kubeconfig"
  value       = "aws eks update-kubeconfig --region ${var.aws_region} --name ${module.eks.cluster_name}"
}

# Compliance outputs
output "compliance_tags" {
  description = "Compliance tags applied to resources"
  value       = local.common_tags
}

output "audit_configuration" {
  description = "Audit configuration details for compliance reporting"
  value = {
    vault_audit_enabled      = true
    eks_logging_enabled      = true
    audit_retention_days     = var.audit_log_retention_days
    encryption_at_rest       = true
    kms_key_rotation_enabled = true
  }
}
