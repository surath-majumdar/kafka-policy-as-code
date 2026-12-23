package main_test

import data.main.deny

topic(spec, annotations) := {
    "apiVersion": "platform.confluent.io/v1beta1",
    "kind": "KafkaTopic",
    "metadata": {"name": "test-topic", "annotations": annotations},
    "spec": spec,
}

test_topic_partitions_pass if {
    res := deny with input as topic({"partitionCount": 6}, {})
        with data.global_limits.topic_partitions as 6
    count(res) == 0
}

test_topic_partitions_wrong_count_denied if {
    res := deny with input as topic({"partitionCount": 3}, {})
        with data.global_limits.topic_partitions as 6
    count(res) == 1
    some msg in res
    contains(msg, "requests 3 partitions")
}

test_topic_approved_exception_pass if {
    res := deny with input as topic({"partitionCount": 15}, {"governance.confluent.io/approved-ticket": "CHG-00015"})
        with data.global_limits.topic_partitions as 6
    count(res) == 0
}

test_topic_unapproved_ticket_denied if {
    res := deny with input as topic({"partitionCount": 15}, {"governance.confluent.io/approved-ticket": "CHG-00000"})
        with data.global_limits.topic_partitions as 6
    count(res) == 1
}

test_topic_over_approved_limit_denied if {
    res := deny with input as topic({"partitionCount": 50}, {"governance.confluent.io/approved-ticket": "CHG-00015"})
        with data.global_limits.topic_partitions as 6
    count(res) == 1
}

test_topic_missing_partition_count_denied if {
    res := deny with input as topic({"replicas": 3}, {})
        with data.global_limits.topic_partitions as 6
    count(res) == 1
    some msg in res
    contains(msg, "must set spec.partitionCount")
}

# Regression: "partitions" is not the Confluent for Kubernetes field name
test_topic_wrong_field_name_denied if {
    res := deny with input as topic({"partitions": 6}, {})
        with data.global_limits.topic_partitions as 6
    count(res) == 1
}

# The real mandate file must supply the limit (no mock here)
test_mandate_file_has_topic_partitions if {
    is_number(data.global_limits.topic_partitions)
}
