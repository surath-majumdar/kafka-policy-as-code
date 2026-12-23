package main

# Mandate 1: High Availability (brokers)
deny contains msg if {
    input.kind == "Kafka"
    min_rep := data.cluster_mandates.min_replicas
    not has_min_replicas(input, min_rep)
    msg := sprintf("Governance Violation: Cluster '%v' requires at least %v replicas.", [resource_name(input), min_rep])
}

# Mandate 1: High Availability (controller quorum)
deny contains msg if {
    input.kind == "KRaftController"
    not has_min_replicas(input, data.cluster_mandates.kraft_controller_nodes)
    msg := "Governance Violation: Kraft controller node count does not meet enterprise minimum."
}

# False when the field is missing, so an unset replica count is denied
has_min_replicas(manifest, minimum) if {
    is_number(manifest.spec.replicas)
    manifest.spec.replicas >= minimum
}

# Mandate 2: Storage Class Enforcement (Kafka and KRaft)
deny contains msg if {
    managed_kinds[input.kind]
    storage_req := data.cluster_mandates.storage_class
    not has_storage_class(input, storage_req)
    msg := sprintf("Governance Violation: %v '%v' must use approved storage class: %v", [input.kind, resource_name(input), storage_req])
}

has_storage_class(manifest, required) if {
    manifest.spec.storageClass.name == required
}

# Mandate 4: Fault Tolerance and Node Distribution (Kafka and KRaft)
deny contains msg if {
    managed_kinds[input.kind]
    node_label := data.multi_az_mandates.node_label
    not has_pod_anti_affinity(input, node_label)
    msg := sprintf("Governance Violation: %v requires a hard podAntiAffinity rule on %v in the podTemplate.", [input.kind, node_label])
}

# "preferred" anti-affinity is only a hint to the scheduler, so it does not count
has_pod_anti_affinity(manifest, node_label) if {
    some term in manifest.spec.podTemplate.affinity.podAntiAffinity.requiredDuringSchedulingIgnoredDuringExecution
    term.topologyKey == node_label
}
