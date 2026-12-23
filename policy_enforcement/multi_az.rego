package main

# Mandate 5: Multi-AZ Distribution (Topology Spread)
deny contains msg if {
    managed_kinds[input.kind]
    zone_label := data.multi_az_mandates.zone_label
    not has_valid_topology_spread(input, zone_label)
    msg := sprintf("Governance Violation: %v must define topologySpreadConstraints on %v with whenUnsatisfiable: DoNotSchedule.", [input.kind, zone_label])
}

has_valid_topology_spread(manifest, zone_label) if {
    some constraint in manifest.spec.podTemplate.topologySpreadConstraints
    constraint.topologyKey == zone_label
    constraint.whenUnsatisfiable == "DoNotSchedule"
}

# Mandate 6: Broker Rack Awareness (brokers only; controllers have no racks)
deny contains msg if {
    input.kind == "Kafka"
    zone_label := data.multi_az_mandates.zone_label
    not has_rack_awareness(input, zone_label)
    msg := sprintf("Governance Violation: Kafka rackAssignment.nodeLabels must include %v.", [zone_label])
}

has_rack_awareness(manifest, zone_label) if {
    zone_label in manifest.spec.rackAssignment.nodeLabels
}
