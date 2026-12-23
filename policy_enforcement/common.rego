package main

# Confluent for Kubernetes kinds governed by the cluster mandates
managed_kinds := {"Kafka", "KRaftController"}

# Always defined, so a manifest without a name still produces a message
resource_name(manifest) := object.get(manifest, ["metadata", "name"], "<unnamed>")

# Fail closed: without mandate data (e.g. a forgotten --data flag) rules that
# read a limit would be undefined and silently skipped.
required_mandates := {
    ["cluster_mandates", "min_replicas"],
    ["cluster_mandates", "kraft_controller_nodes"],
    ["cluster_mandates", "storage_class"],
    ["aws_mandates", "region"],
    ["multi_az_mandates", "zone_label"],
    ["multi_az_mandates", "node_label"],
    ["global_limits", "topic_partitions"],
}

mandate_loaded(["cluster_mandates", key]) if data.cluster_mandates[key]

mandate_loaded(["aws_mandates", key]) if data.aws_mandates[key]

mandate_loaded(["multi_az_mandates", key]) if data.multi_az_mandates[key]

mandate_loaded(["global_limits", key]) if data.global_limits[key]

deny contains msg if {
    governed_kinds := managed_kinds | {"KafkaTopic"}
    governed_kinds[input.kind]
    some path in required_mandates
    not mandate_loaded(path)
    msg := sprintf("Governance Violation: mandate '%v' is not loaded. Run conftest with --data policy_mandates/.", [concat(".", path)])
}
