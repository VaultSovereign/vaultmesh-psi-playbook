# Contributing to VaultMesh PSI Swarm

Thank you for your interest in contributing to VaultMesh PSI Swarm! This document provides guidelines and best practices for contributing.

## Code of Conduct

- Be respectful and inclusive
- Focus on constructive feedback
- Collaborate openly
- Prioritize security and compliance

## Getting Started

1. **Fork the repository**
2. **Clone your fork**
   ```bash
   git clone https://github.com/YOUR_USERNAME/vaultmesh-psi-playbook.git
   cd vaultmesh-psi-playbook
   ```

3. **Add upstream remote**
   ```bash
   git remote add upstream https://github.com/VaultSovereign/vaultmesh-psi-playbook.git
   ```

4. **Create a feature branch**
   ```bash
   git checkout -b feature/your-feature-name
   ```

## Development Workflow

### 1. Make Changes

Follow these guidelines:

#### Terraform
- Use consistent formatting: `terraform fmt -recursive`
- Add comments for complex logic
- Follow HashiCorp naming conventions
- Use variables for all configurable values
- Add validation rules where applicable

#### Helm Charts
- Follow Kubernetes best practices
- Use helpers for repeated logic
- Document all values in comments
- Test with all environment values files

#### Policies
- Write clear, maintainable policy code
- Add inline documentation
- Include test cases
- Explain the compliance requirement

#### Documentation
- Use clear, concise language
- Include code examples
- Update README if adding features
- Add runbooks for operational procedures

### 2. Test Changes

#### Terraform Testing
```bash
# Format check
terraform fmt -check -recursive terraform/

# Initialize and validate
cd terraform/aws
terraform init -backend=false
terraform validate

# Run tflint
tflint --init
tflint

# Security scan
checkov -d terraform/
tfsec terraform/
```

#### Helm Testing
```bash
# Lint charts
helm lint helm/vaultmesh-psi-swarm/
helm lint helm/vaultmesh-psi-swarm/ -f helm/vaultmesh-psi-swarm/values-production.yaml

# Template and validate
helm template vaultmesh-psi-swarm helm/vaultmesh-psi-swarm/ \
  -f helm/vaultmesh-psi-swarm/values-production.yaml \
  | kubeval --strict

# Security scan
trivy config helm/vaultmesh-psi-swarm/
```

#### Policy Testing
```bash
# Test Sentinel policies
cd policies/sentinel
sentinel test

# Test OPA policies
cd policies/opa
opa test . -v
opa check *.rego
```

### 3. Commit Changes

Follow conventional commit format:

```
<type>(<scope>): <subject>

<body>

<footer>
```

Types:
- `feat`: New feature
- `fix`: Bug fix
- `docs`: Documentation changes
- `style`: Code style changes (formatting, etc.)
- `refactor`: Code refactoring
- `test`: Adding or updating tests
- `chore`: Maintenance tasks
- `security`: Security fixes

Examples:
```
feat(terraform): Add GCP multi-region support

- Add us-central1 as additional DR region
- Update network configuration for multi-region
- Add corresponding Sentinel policies

Closes #123
```

```
security(opa): Enforce minimum TLS version 1.2

Update container-security.rego to enforce TLS 1.2 minimum
for all ingress resources per PCI-DSS requirement 4.1

Refs: PCI-DSS v4.0 Requirement 4.1
```

### 4. Push and Create PR

```bash
# Push to your fork
git push origin feature/your-feature-name

# Create pull request on GitHub
```

## Pull Request Guidelines

### PR Title
Use conventional commit format for PR title

### PR Description Template

```markdown
## Description
Brief description of changes

## Type of Change
- [ ] Bug fix
- [ ] New feature
- [ ] Breaking change
- [ ] Documentation update
- [ ] Security fix

## Compliance Impact
- [ ] SOC2 controls affected: [list controls]
- [ ] PCI-DSS requirements affected: [list requirements]
- [ ] No compliance impact

## Testing
- [ ] Terraform fmt/validate passed
- [ ] Helm lint passed
- [ ] Security scans passed
- [ ] Policy tests passed
- [ ] Manual testing completed

## Checklist
- [ ] Code follows project conventions
- [ ] Documentation updated
- [ ] Tests added/updated
- [ ] No secrets in code
- [ ] Compliance verified
- [ ] Backward compatible (or breaking change documented)

## Related Issues
Fixes #123
Refs #456
```

### PR Review Process

1. **Automated Checks**: CI/CD pipeline must pass
2. **Security Review**: Security team review for security-related changes
3. **Compliance Review**: Compliance team review for policy changes
4. **Code Review**: At least 2 approvals required
5. **Final Review**: Platform team lead approval

## Security Guidelines

### Never Commit Secrets

- No API keys, passwords, or tokens
- No private keys or certificates
- Use example/placeholder values
- Reference secrets management in docs

### Security Scanning

All PRs are automatically scanned for:
- Secrets (Gitleaks)
- Vulnerabilities (Trivy)
- Infrastructure issues (Checkov, tfsec)
- Container security (Kubescape)

### Reporting Security Issues

**DO NOT** open public issues for security vulnerabilities.

Email: security@vaultmesh.io

Include:
- Description of vulnerability
- Steps to reproduce
- Potential impact
- Suggested fix (if any)

## Compliance Guidelines

### SOC2 Requirements

When making changes that affect SOC2 controls:

1. Document the control mapping
2. Ensure audit logging is maintained
3. Verify encryption requirements
4. Update compliance documentation

### PCI-DSS Requirements

When making changes that affect PCI-DSS:

1. Reference specific requirement numbers
2. Verify network segmentation
3. Ensure encryption standards
4. Update compliance documentation

## Documentation Standards

### Code Documentation

- Add comments for complex logic
- Document all variables and outputs
- Include examples in READMEs
- Update architecture diagrams if needed

### Runbooks

When adding new features, create/update runbooks for:
- Deployment procedures
- Troubleshooting guides
- Incident response
- Maintenance tasks

### Compliance Documentation

Update compliance docs when changing:
- Security controls
- Encryption settings
- Audit logging
- Access controls
- Network policies

## Release Process

1. **Version Bump**: Update version in Chart.yaml and relevant files
2. **Changelog**: Update CHANGELOG.md
3. **Tag Release**: Create git tag (e.g., v1.1.0)
4. **Release Notes**: Document changes, breaking changes, migration guide
5. **Announcement**: Notify stakeholders

## Questions?

- **Slack**: #vaultmesh-psi-contributors
- **Email**: platform-team@vaultmesh.io
- **Discussions**: GitHub Discussions

## License

By contributing, you agree that your contributions will be licensed under the same license as the project.

---

**Thank you for contributing to VaultMesh PSI Swarm!**
