package main_test

import data.main.deny

# Known-good resources. Each test changes ONE thing and expects ONE denial, so a
# rule that stops firing (or fires for the wrong reason) breaks a test.
pod_template := {
    "serviceAccountName": "confluent-kafka",
    "affinity": {
        "nodeAffinity": {"requiredDuringSchedulingIgnoredDuringExecution": {"nodeSelectorTerms": [{"matchExpressions": [{
            "key": "topology.kubernetes.io/region",
            "operator": "In",
            "values": ["us-west-2"],
        }]}]}},
        "podAntiAffinity": {"requiredDuringSchedulingIgnoredDuringExecution": [{"topologyKey": "kubernetes.io/hostname"}]},
    },
    "topologySpreadConstraints": [{
        "maxSkew": 1,
        "topologyKey": "topology.kubernetes.io/zone",
        "whenUnsatisfiable": "DoNotSchedule",
    }],
}

good_controller := {
    "kind": "KRaftController",
    "metadata": {"name": "test"},
    "spec": {
        "replicas": 3,
        "storageClass": {"name": "gp3-encrypted"},
        "podTemplate": pod_template,
    },
}

good_kafka := {
    "kind": "Kafka",
    "metadata": {"name": "test"},
    "spec": {
        "replicas": 3,
        "storageClass": {"name": "gp3-encrypted"},
        "rackAssignment": {"nodeLabels": ["topology.kubernetes.io/zone"]},
        "podTemplate": pod_template,
    },
}

removed(resource, path) := json.patch(resource, [{"op": "remove", "path": path}])

replaced(resource, path, value) := json.patch(resource, [{"op": "replace", "path": path, "value": value}])

# True when the resource is denied exactly once, for the expected reason
denied_only_for(resource, text) if {
    res := deny with input as resource
    count(res) == 1
    some msg in res
    contains(msg, text)
}

test_good_kafka_has_no_violations if {
    res := deny with input as good_kafka
    count(res) == 0
}

test_good_controller_has_no_violations if {
    res := deny with input as good_controller
    count(res) == 0
}

test_missing_mandate_data_denied if {
    res := deny with input as good_kafka with data.aws_mandates as {}
    some msg in res
    contains(msg, "mandate 'aws_mandates.region' is not loaded")
}
