# OPA Policy: Container Security
# Enforces container security best practices for SOC2/PCI-DSS compliance

package kubernetes.admission

import future.keywords.contains
import future.keywords.if

# Deny containers running as root
deny[msg] {
    input.request.kind.kind == "Pod"
    some container in input.request.object.spec.containers
    not container.securityContext.runAsNonRoot
    msg := sprintf("Container %v must not run as root", [container.name])
}

# Deny privileged containers
deny[msg] {
    input.request.kind.kind == "Pod"
    some container in input.request.object.spec.containers
    container.securityContext.privileged == true
    msg := sprintf("Container %v must not be privileged", [container.name])
}

# Deny containers with privilege escalation
deny[msg] {
    input.request.kind.kind == "Pod"
    some container in input.request.object.spec.containers
    container.securityContext.allowPrivilegeEscalation == true
    msg := sprintf("Container %v must not allow privilege escalation", [container.name])
}

# Require read-only root filesystem
deny[msg] {
    input.request.kind.kind == "Pod"
    some container in input.request.object.spec.containers
    not container.securityContext.readOnlyRootFilesystem == true
    msg := sprintf("Container %v must have read-only root filesystem", [container.name])
}

# Deny containers with dangerous capabilities
deny[msg] {
    input.request.kind.kind == "Pod"
    some container in input.request.object.spec.containers
    some cap in container.securityContext.capabilities.add
    cap in ["SYS_ADMIN", "SYS_CHROOT", "SYS_MODULE", "NET_ADMIN"]
    msg := sprintf("Container %v has dangerous capability: %v", [container.name, cap])
}

# Require all capabilities to be dropped
deny[msg] {
    input.request.kind.kind == "Pod"
    some container in input.request.object.spec.containers
    not "ALL" in container.securityContext.capabilities.drop
    msg := sprintf("Container %v must drop all capabilities", [container.name])
}

# Require seccomp profile
deny[msg] {
    input.request.kind.kind == "Pod"
    not input.request.object.spec.securityContext.seccompProfile.type
    msg := "Pod must define a seccomp profile"
}

# Deny host network access
deny[msg] {
    input.request.kind.kind == "Pod"
    input.request.object.spec.hostNetwork == true
    msg := "Pod must not use host network"
}

# Deny host PID namespace
deny[msg] {
    input.request.kind.kind == "Pod"
    input.request.object.spec.hostPID == true
    msg := "Pod must not use host PID namespace"
}

# Deny host IPC namespace
deny[msg] {
    input.request.kind.kind == "Pod"
    input.request.object.spec.hostIPC == true
    msg := "Pod must not use host IPC namespace"
}

# Require resource limits
deny[msg] {
    input.request.kind.kind == "Pod"
    some container in input.request.object.spec.containers
    not container.resources.limits.cpu
    msg := sprintf("Container %v must have CPU limit", [container.name])
}

deny[msg] {
    input.request.kind.kind == "Pod"
    some container in input.request.object.spec.containers
    not container.resources.limits.memory
    msg := sprintf("Container %v must have memory limit", [container.name])
}

# Require resource requests
deny[msg] {
    input.request.kind.kind == "Pod"
    some container in input.request.object.spec.containers
    not container.resources.requests.cpu
    msg := sprintf("Container %v must have CPU request", [container.name])
}

deny[msg] {
    input.request.kind.kind == "Pod"
    some container in input.request.object.spec.containers
    not container.resources.requests.memory
    msg := sprintf("Container %v must have memory request", [container.name])
}

# Require image pull policy
deny[msg] {
    input.request.kind.kind == "Pod"
    some container in input.request.object.spec.containers
    not container.imagePullPolicy == "Always"
    not container.imagePullPolicy == "IfNotPresent"
    msg := sprintf("Container %v must have valid imagePullPolicy", [container.name])
}

# Deny images from untrusted registries
allowed_registries := [
    "docker.io/vaultmesh",
    "hashicorp",
    "gcr.io/vaultmesh",
]

deny[msg] {
    input.request.kind.kind == "Pod"
    some container in input.request.object.spec.containers
    image := container.image
    not is_allowed_registry(image)
    msg := sprintf("Container %v uses untrusted registry: %v", [container.name, image])
}

is_allowed_registry(image) {
    some registry in allowed_registries
    startswith(image, registry)
}

# Require latest tag not to be used (PCI-DSS best practice)
deny[msg] {
    input.request.kind.kind == "Pod"
    some container in input.request.object.spec.containers
    endswith(container.image, ":latest")
    msg := sprintf("Container %v must not use ':latest' tag", [container.name])
}
