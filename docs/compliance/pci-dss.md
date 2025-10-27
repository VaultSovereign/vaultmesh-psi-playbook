# PCI-DSS v4.0 Compliance Guide

## Overview

This document outlines how VaultMesh PSI Swarm meets PCI Data Security Standard (PCI-DSS) v4.0 requirements for handling cardholder data.

## Scope

This implementation assumes VaultMesh PSI Swarm processes, transmits, or stores cardholder data (CHD) in memory during PSI computations.

## Requirements

### 1. Install and Maintain Network Security Controls

#### 1.2 - Network Security Controls

**Requirement**: Network security controls (NSCs) are configured and maintained.

**Implementation**:
- Private subnets for all cardholder data environments (CDE)
- NetworkPolicies restricting pod-to-pod communication
- Security groups with deny-by-default rules
- NAT gateways for outbound-only internet access

**Evidence**:
- `terraform/modules/vpc/main.tf` - Private subnet configuration
- `policies/opa/network-security.rego` - NetworkPolicy enforcement
- `helm/vaultmesh-psi-swarm/values.yaml` - Network isolation

**Testing**: Quarterly network segmentation verification

### 2. Apply Secure Configurations

#### 2.2 - System Components Hardened

**Requirement**: System components are configured and managed securely.

**Implementation**:
- Pod Security Standards (Restricted)
- Read-only root filesystem
- Non-root user execution
- Dropped capabilities
- No privileged containers

**Evidence**:
- `helm/vaultmesh-psi-swarm/values.yaml` - Security contexts
- `policies/opa/container-security.rego` - Security policies

**Testing**: Automated OPA policy validation in CI/CD

### 3. Protect Stored Account Data

#### 3.4 - Cryptography to Protect PAN

**Requirement**: PAN is protected wherever it is stored.

**Implementation**:
- At-rest encryption using AWS KMS / Cloud KMS
- Encrypted EBS volumes (AES-256)
- Encrypted S3 buckets
- Vault transit encryption for application data

**Evidence**:
- `terraform/aws/main.tf` - KMS key configuration
- `terraform/gcp/main.tf` - Cloud KMS configuration
- All storage resources have `encryption = true`

**Testing**: Monthly encryption verification

### 4. Protect Cardholder Data with Strong Cryptography

#### 4.1 - Strong Cryptography for Transmission

**Requirement**: Processes and mechanisms are in place to protect account data transmitted over open, public networks.

**Implementation**:
- TLS 1.2 minimum (TLS 1.3 preferred)
- cert-manager for certificate management
- Mutual TLS (mTLS) between services
- Strong cipher suites only

**Evidence**:
- `helm/vaultmesh-psi-swarm/values.yaml` - TLS configuration
- Vault configuration: `tls_min_version = "tls12"`

**Testing**: Quarterly TLS configuration review

### 8. Identify Users and Authenticate Access

#### 8.2 - Strong User Authentication

**Requirement**: User identity is verified before access is granted.

**Implementation**:
- AWS IAM with MFA required
- Workload Identity (IRSA / GCP WI)
- Service account tokens with rotation
- Vault authentication methods

**Evidence**:
- `terraform/aws/main.tf` - IAM configurations
- `helm/vaultmesh-psi-swarm/values.yaml` - Service account setup

**Testing**: Quarterly access review

### 10. Log and Monitor All Access

#### 10.2 - Audit Logs to Reconstruct Events

**Requirement**: Audit logs are implemented to support the detection of anomalies and suspicious activity.

**Implementation**:
- Vault audit logging (JSON format)
- EKS control plane logging (all types)
- CloudWatch log aggregation
- 365-day retention minimum

**Evidence**:
- `terraform/aws/main.tf` - CloudWatch configuration
- `helm/vaultmesh-psi-swarm/values.yaml` - Audit settings
- `audit_log_retention_days = 365`

**Testing**: Monthly log review

#### 10.7 - Audit Log Retention

**Requirement**: Audit log history is retained and available for analysis.

**Implementation**:
- 365-day retention for all audit logs
- Immutable log storage (S3 Object Lock)
- Automated backup to secondary region
- Log integrity validation

**Evidence**:
- `terraform/aws/variables.tf` - Retention validation
- CloudWatch log groups with retention policies

**Testing**: Quarterly retention verification

### 11. Test Security Systems Regularly

#### 11.3 - Vulnerability Assessments

**Requirement**: External and internal vulnerabilities are regularly identified, prioritized, and addressed.

**Implementation**:
- Daily: Trivy container scanning
- On PR: Checkov, tfsec infrastructure scanning
- Weekly: Kubescape K8s security scanning
- Monthly: External penetration testing

**Evidence**:
- `.github/workflows/security-audit.yml` - Automated scanning
- Trivy, Checkov, tfsec configurations

**Testing**: Continuous via CI/CD

### 12. Support Information Security

#### 12.3 - Risks are Formally Identified and Managed

**Requirement**: Risks to the CDE are formally identified, evaluated, and managed.

**Implementation**:
- Sentinel policies for infrastructure risks
- OPA policies for runtime risks
- Automated policy enforcement
- Risk assessment documentation

**Evidence**:
- `policies/sentinel/` - Infrastructure policies
- `policies/opa/` - Runtime policies
- `docs/risk-assessment.md` - Risk documentation

**Testing**: Quarterly policy review

## Cardholder Data Environment (CDE)

### In-Scope Components

1. **PSI Compute Pods** - Process CHD in memory
2. **Vault Cluster** - May store encrypted CHD
3. **Network Infrastructure** - Transmits CHD
4. **Audit Logs** - May contain CHD metadata

### Out-of-Scope Components

1. **Monitoring Systems** - No CHD access
2. **CI/CD Pipelines** - No CHD access
3. **Development Environments** - No real CHD

## Network Segmentation

```
Internet
    │
    ▼
┌─────────────────────────────────────┐
│  Public Subnets (DMZ)               │
│  - Load Balancers Only              │
│  - No CHD Processing                │
└─────────────────────────────────────┘
    │
    ▼
┌─────────────────────────────────────┐
│  Private Subnets (CDE)              │
│  - Vault Cluster                    │
│  - PSI Compute Nodes                │
│  - NetworkPolicies Enforced         │
│  - No Direct Internet Access        │
└─────────────────────────────────────┘
    │
    ▼
┌─────────────────────────────────────┐
│  Data Subnets (Restricted CDE)      │
│  - Encrypted Storage Only           │
│  - Database/KMS Access              │
└─────────────────────────────────────┘
```

## Quarterly Security Tasks

### Q1
- [ ] Penetration test
- [ ] Vulnerability scan
- [ ] Access review
- [ ] Policy review

### Q2
- [ ] Network segmentation test
- [ ] DR failover drill
- [ ] Encryption verification
- [ ] Log review

### Q3
- [ ] Penetration test
- [ ] Vulnerability scan
- [ ] Backup restore test
- [ ] Security training

### Q4
- [ ] Annual PCI-DSS assessment
- [ ] Complete remediation
- [ ] Update documentation
- [ ] Attest compliance

## ASV Scanning

**Requirement**: Quarterly Approved Scanning Vendor (ASV) scans required.

**Implementation**:
- Automated external scans via ASV partner
- Critical vulnerabilities remediated within 30 days
- Passing scan required for compliance

## Attestation of Compliance (AOC)

Annual Self-Assessment Questionnaire (SAQ) completion required for service providers.

**SAQ Type**: SAQ D (Service Provider)

**QSA**: Qualified Security Assessor engagement for Level 1/2 service providers.

---

**Maintained By**: Security & Compliance Team  
**Last Review**: 2025-10-27  
**Next Review**: 2026-01-27  
**PCI-DSS Version**: 4.0
