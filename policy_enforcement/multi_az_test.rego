package main_test

# Mandate 5: Multi-AZ Distribution
spread := "/spec/podTemplate/topologySpreadConstraints"

test_kafka_missing_spread_denied if denied_only_for(removed(good_kafka, spread), "topologySpreadConstraints")

test_controller_missing_spread_denied if denied_only_for(removed(good_controller, spread), "topologySpreadConstraints")

test_spread_wrong_key_denied if {
    denied_only_for(replaced(good_kafka, concat("", [spread, "/0/topologyKey"]), "kubernetes.io/hostname"), "topologySpreadConstraints")
}

test_spread_best_effort_denied if {
    denied_only_for(replaced(good_kafka, concat("", [spread, "/0/whenUnsatisfiable"]), "ScheduleAnyway"), "topologySpreadConstraints")
}

# Mandate 6: Broker Rack Awareness
test_missing_rack_assignment_denied if denied_only_for(removed(good_kafka, "/spec/rackAssignment"), "rackAssignment.nodeLabels")

test_rack_wrong_label_denied if {
    denied_only_for(replaced(good_kafka, "/spec/rackAssignment/nodeLabels", ["kubernetes.io/hostname"]), "rackAssignment.nodeLabels")
}

# Regression: "rack.topology" is not a Confluent for Kubernetes field
test_old_rack_field_denied if {
    old := json.patch(good_kafka, [
        {"op": "remove", "path": "/spec/rackAssignment"},
        {"op": "add", "path": "/spec/rack", "value": {"topology": "topology.kubernetes.io/zone"}},
    ])
    denied_only_for(old, "rackAssignment.nodeLabels")
}
