package main_test

# Mandate 1: High Availability
test_kafka_low_replicas_denied if denied_only_for(replaced(good_kafka, "/spec/replicas", 2), "requires at least 3 replicas")

test_kafka_missing_replicas_denied if denied_only_for(removed(good_kafka, "/spec/replicas"), "requires at least 3 replicas")

test_controller_low_replicas_denied if denied_only_for(replaced(good_controller, "/spec/replicas", 1), "controller node count")

test_controller_missing_replicas_denied if denied_only_for(removed(good_controller, "/spec/replicas"), "controller node count")

test_unnamed_cluster_still_denied if {
    denied_only_for(removed(replaced(good_kafka, "/spec/replicas", 1), "/metadata"), "<unnamed>")
}

# Mandate 2: Storage Security
test_kafka_wrong_storage_denied if denied_only_for(replaced(good_kafka, "/spec/storageClass/name", "gp2"), "approved storage class")

test_kafka_missing_storage_denied if denied_only_for(removed(good_kafka, "/spec/storageClass"), "approved storage class")

test_controller_wrong_storage_denied if denied_only_for(replaced(good_controller, "/spec/storageClass/name", "gp2"), "approved storage class")

# Mandate 4: Fault Tolerance and Node Distribution
anti_affinity := "/spec/podTemplate/affinity/podAntiAffinity"

test_kafka_missing_anti_affinity_denied if denied_only_for(removed(good_kafka, anti_affinity), "podAntiAffinity")

test_controller_missing_anti_affinity_denied if denied_only_for(removed(good_controller, anti_affinity), "podAntiAffinity")

test_anti_affinity_wrong_key_denied if {
    wrong := {"requiredDuringSchedulingIgnoredDuringExecution": [{"topologyKey": "bogus"}]}
    denied_only_for(replaced(good_kafka, anti_affinity, wrong), "podAntiAffinity")
}

test_anti_affinity_preferred_only_denied if {
    soft := {"preferredDuringSchedulingIgnoredDuringExecution": [{"weight": 100, "podAffinityTerm": {"topologyKey": "kubernetes.io/hostname"}}]}
    denied_only_for(replaced(good_kafka, anti_affinity, soft), "podAntiAffinity")
}
