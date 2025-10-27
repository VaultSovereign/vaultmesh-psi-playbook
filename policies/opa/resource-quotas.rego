# OPA Policy: Resource Quotas
# Enforces resource quotas and limits for cost management

package kubernetes.admission

import future.keywords.contains
import future.keywords.if

# Maximum resource limits per container
max_cpu := 8
max_memory_gi := 16

# Deny containers exceeding CPU limit
deny[msg] {
    input.request.kind.kind == "Pod"
    some container in input.request.object.spec.containers
    cpu_limit := parse_cpu(container.resources.limits.cpu)
    cpu_limit > max_cpu
    msg := sprintf("Container %v exceeds maximum CPU limit of %v cores", [container.name, max_cpu])
}

# Deny containers exceeding memory limit
deny[msg] {
    input.request.kind.kind == "Pod"
    some container in input.request.object.spec.containers
    memory_limit := parse_memory_gi(container.resources.limits.memory)
    memory_limit > max_memory_gi
    msg := sprintf("Container %v exceeds maximum memory limit of %vGi", [container.name, max_memory_gi])
}

# Parse CPU value to cores
parse_cpu(cpu) = result {
    endswith(cpu, "m")
    result := to_number(trim_suffix(cpu, "m")) / 1000
}

parse_cpu(cpu) = result {
    not endswith(cpu, "m")
    result := to_number(cpu)
}

# Parse memory value to GiB
parse_memory_gi(memory) = result {
    endswith(memory, "Gi")
    result := to_number(trim_suffix(memory, "Gi"))
}

parse_memory_gi(memory) = result {
    endswith(memory, "Mi")
    result := to_number(trim_suffix(memory, "Mi")) / 1024
}

parse_memory_gi(memory) = result {
    endswith(memory, "G")
    result := to_number(trim_suffix(memory, "G"))
}

parse_memory_gi(memory) = result {
    endswith(memory, "M")
    result := to_number(trim_suffix(memory, "M")) / 1024
}

# Require ResourceQuota in namespaces
deny[msg] {
    input.request.kind.kind == "Namespace"
    input.request.operation == "CREATE"
    not has_resource_quota
    msg := "Namespace must have a ResourceQuota defined"
}

has_resource_quota {
    some quota in data.kubernetes.resourcequotas
    quota.metadata.namespace == input.request.object.metadata.name
}

# Deny namespaces without LimitRange
deny[msg] {
    input.request.kind.kind == "Namespace"
    input.request.operation == "CREATE"
    not has_limit_range
    msg := "Namespace must have a LimitRange defined"
}

has_limit_range {
    some limit in data.kubernetes.limitranges
    limit.metadata.namespace == input.request.object.metadata.name
}

# Maximum number of replicas for Deployments
max_replicas := 50

deny[msg] {
    input.request.kind.kind == "Deployment"
    replicas := input.request.object.spec.replicas
    replicas > max_replicas
    msg := sprintf("Deployment exceeds maximum replicas of %v", [max_replicas])
}

# Deny PersistentVolumeClaims exceeding size limit
max_storage_gi := 1000

deny[msg] {
    input.request.kind.kind == "PersistentVolumeClaim"
    storage := parse_storage_gi(input.request.object.spec.resources.requests.storage)
    storage > max_storage_gi
    msg := sprintf("PersistentVolumeClaim exceeds maximum storage of %vGi", [max_storage_gi])
}

parse_storage_gi(storage) = result {
    endswith(storage, "Gi")
    result := to_number(trim_suffix(storage, "Gi"))
}

parse_storage_gi(storage) = result {
    endswith(storage, "Ti")
    result := to_number(trim_suffix(storage, "Ti")) * 1024
}
