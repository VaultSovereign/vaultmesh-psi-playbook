# Sentinel Configuration
# Defines policy sets and enforcement levels

policy "cost-management" {
    source = "./cost-management.sentinel"
    enforcement_level = "soft-mandatory"
}

policy "security-compliance" {
    source = "./security-compliance.sentinel"
    enforcement_level = "hard-mandatory"
}

policy "pci-dss-compliance" {
    source = "./pci-dss-compliance.sentinel"
    enforcement_level = "hard-mandatory"
}
