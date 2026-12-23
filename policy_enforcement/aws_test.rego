package main_test

import data.main.deny

# Region Enforcement
node_terms := "/spec/podTemplate/affinity/nodeAffinity/requiredDuringSchedulingIgnoredDuringExecution/nodeSelectorTerms"

region_term(regions) := {"matchExpressions": [{"key": "topology.kubernetes.io/region", "operator": "In", "values": regions}]}

test_wrong_region_denied if denied_only_for(replaced(good_kafka, node_terms, [region_term(["us-east-1"])]), "restricted to region us-west-2")

test_extra_region_denied if denied_only_for(replaced(good_kafka, node_terms, [region_term(["us-west-2", "us-east-1"])]), "restricted to region us-west-2")

# Terms are ORed: one good term must not hide a bad one
test_second_term_other_region_denied if {
    terms := [region_term(["us-west-2"]), region_term(["us-east-1"])]
    denied_only_for(replaced(good_kafka, node_terms, terms), "restricted to region us-west-2")
}

test_missing_region_denied if denied_only_for(removed(good_controller, "/spec/podTemplate/affinity/nodeAffinity"), "restricted to region us-west-2")

# Mandate 3: AWS Identity Integration (IRSA)
service_account(annotations) := {
    "kind": "ServiceAccount",
    "metadata": {"name": "confluent-kafka", "namespace": "confluent", "annotations": annotations},
}

test_missing_service_account_name_denied if denied_only_for(removed(good_kafka, "/spec/podTemplate/serviceAccountName"), "serviceAccountName")

test_default_service_account_denied if denied_only_for(replaced(good_controller, "/spec/podTemplate/serviceAccountName", "default"), "serviceAccountName")

test_valid_role_arn_pass if {
    res := deny with input as service_account({"eks.amazonaws.com/role-arn": "arn:aws:iam::111122223333:role/kafka-role"})
    count(res) == 0
}

test_missing_role_arn_denied if denied_only_for(service_account({}), "valid eks.amazonaws.com/role-arn")

test_empty_role_arn_denied if denied_only_for(service_account({"eks.amazonaws.com/role-arn": ""}), "valid eks.amazonaws.com/role-arn")
