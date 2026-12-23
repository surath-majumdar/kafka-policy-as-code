package main

# Region Enforcement
# The Confluent CRDs have no region field. Region is enforced where Kubernetes
# decides placement: a hard nodeAffinity rule on the node's region label.
deny contains msg if {
    managed_kinds[input.kind]
    region := data.aws_mandates.region
    not is_pinned_to_region(input, region)
    msg := sprintf("Governance Violation: %v deployment must be restricted to region %v with a required nodeAffinity on topology.kubernetes.io/region.", [input.kind, region])
}

# nodeSelectorTerms are ORed by Kubernetes, so every term must pin the region
is_pinned_to_region(manifest, region) if {
    terms := manifest.spec.podTemplate.affinity.nodeAffinity.requiredDuringSchedulingIgnoredDuringExecution.nodeSelectorTerms
    count(terms) > 0
    every term in terms {
        some expression in term.matchExpressions
        expression.key == "topology.kubernetes.io/region"
        expression.operator == "In"
        expression.values == [region]
    }
}

# Mandate 3: AWS Identity Integration (IRSA)
# EKS reads the role from the ServiceAccount, not from the pod, so this is two
# checks: the workload names a dedicated ServiceAccount...
deny contains msg if {
    managed_kinds[input.kind]
    not has_dedicated_service_account(input)
    msg := sprintf("Governance Violation: %v must set podTemplate.serviceAccountName to a dedicated ServiceAccount for IRSA.", [input.kind])
}

has_dedicated_service_account(manifest) if {
    name := manifest.spec.podTemplate.serviceAccountName
    not name in {"", "default"}
}

# ...and that ServiceAccount carries a valid IAM role ARN.
deny contains msg if {
    input.kind == "ServiceAccount"
    input.metadata.namespace == "confluent"
    not has_valid_role_arn(input)
    msg := sprintf("Governance Violation: ServiceAccount '%v' must define a valid eks.amazonaws.com/role-arn annotation for IRSA.", [resource_name(input)])
}

has_valid_role_arn(manifest) if {
    arn := manifest.metadata.annotations["eks.amazonaws.com/role-arn"]
    regex.match(`^arn:aws[a-z-]*:iam::[0-9]{12}:role/.+$`, arn)
}
