Confluent Target Architecture & Governance Guardrails
Document Type: Target Architecture Specification
Scope: Confluent for Kubernetes (CFK) Platform Provisioning

Phase 2: Enterprise Governance Mandates
1. High Availability (HA) Enforcement
To prevent split-brain scenarios and ensure consensus availability during node failures, the KRaft quorum and broker counts must be strictly controlled.

Mandate: The replica count for both Kafka brokers and KRaft controllers must be 3 or greater.

2. Storage Security and Performance Standardization
Enterprise AWS deployments require both optimized I/O for heavy messaging loads and enterprise-grade data-at-rest encryption to meet security compliance.

Mandate: All persistent volume claims associated with Kafka and KRaft components must strictly specify the gp3-encrypted storage class to ensure AWS KMS integration. Requests for unencrypted gp3, legacy gp2, or unclassified storage are explicitly prohibited.

3. AWS Identity Integration (IRSA)
To maintain a zero-trust security posture, Confluent pods must utilize temporary, scoped AWS credentials rather than long-lived access keys.

Mandate: Both Kafka and KRaft components must set podTemplate.serviceAccountName to a dedicated Kubernetes ServiceAccount. That ServiceAccount must carry a valid IAM role in the `eks.amazonaws.com/role-arn` annotation, because EKS reads the role from the ServiceAccount and not from the pod.

4. Fault Tolerance and Node Distribution
To survive individual underlying EC2 instance failures, stateful replicas must not be scheduled on the same physical or virtual hardware.

Mandate: Both Kafka and KRaft components must define a required (hard) Pod Anti-Affinity rule under the podTemplate, using the kubernetes.io/hostname topology key.

5. Multi-AZ Distribution (Topology Spread)
To ensure fault tolerance within the region, replica placement must be distributed across AWS Availability Zones (AZs) rather than relying solely on node-level anti-affinity.

Mandate: Both Kafka and KRaft components must explicitly define topologySpreadConstraints using the topology.kubernetes.io/zone topology key with whenUnsatisfiable set to DoNotSchedule.

6. Broker Rack Awareness
To guarantee that Kafka's internal partition replica placement algorithm aligns with the physical cloud infrastructure, brokers must be aware of the zone they run in.

Mandate: Kafka components must include topology.kubernetes.io/zone in spec.rackAssignment.nodeLabels, and their ServiceAccount must be allowed to read nodes and pods.

7. Region Restriction
Confluent custom resources have no region field, so the region is enforced through Kubernetes scheduling.

Mandate: Both Kafka and KRaft components must define a required nodeAffinity rule that limits topology.kubernetes.io/region to us-west-2.
