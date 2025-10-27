# OPA Policy: Network Security
# Enforces network policies and segmentation for PCI-DSS compliance

package kubernetes.admission

import future.keywords.contains
import future.keywords.if

# Require NetworkPolicy for all namespaces
deny[msg] {
    input.request.kind.kind == "Namespace"
    input.request.operation == "CREATE"
    not has_network_policy
    msg := "Namespace must have a NetworkPolicy defined"
}

has_network_policy {
    some policy in data.kubernetes.networkpolicies
    policy.metadata.namespace == input.request.object.metadata.name
}

# Deny services with type LoadBalancer without annotation
deny[msg] {
    input.request.kind.kind == "Service"
    input.request.object.spec.type == "LoadBalancer"
    not input.request.object.metadata.annotations["service.beta.kubernetes.io/aws-load-balancer-internal"]
    msg := "LoadBalancer services must be internal (PCI-DSS requirement)"
}

# Require ingress to use TLS
deny[msg] {
    input.request.kind.kind == "Ingress"
    count(input.request.object.spec.tls) == 0
    msg := "Ingress must use TLS (PCI-DSS requirement)"
}

# Deny ingress without cert-manager annotation
deny[msg] {
    input.request.kind.kind == "Ingress"
    not input.request.object.metadata.annotations["cert-manager.io/cluster-issuer"]
    msg := "Ingress must use cert-manager for certificate management"
}

# Require network policy for pods with sensitive labels
deny[msg] {
    input.request.kind.kind == "Pod"
    input.request.object.metadata.labels["data-classification"] == "confidential"
    not has_pod_network_policy
    msg := "Pods with confidential data must have NetworkPolicy"
}

has_pod_network_policy {
    some policy in data.kubernetes.networkpolicies
    policy.metadata.namespace == input.request.object.metadata.namespace
    matches_pod_selector(policy.spec.podSelector, input.request.object.metadata.labels)
}

matches_pod_selector(selector, labels) {
    count(selector.matchLabels) == 0
}

matches_pod_selector(selector, labels) {
    selector.matchLabels[key] == labels[key]
}

# Deny egress to internet without explicit NetworkPolicy
deny[msg] {
    input.request.kind.kind == "NetworkPolicy"
    some egress in input.request.object.spec.egress
    count(egress.to) == 0
    msg := "NetworkPolicy must not allow unrestricted egress"
}

# Require specific ports in NetworkPolicy
deny[msg] {
    input.request.kind.kind == "NetworkPolicy"
    some ingress in input.request.object.spec.ingress
    count(ingress.ports) == 0
    msg := "NetworkPolicy ingress must specify allowed ports"
}
