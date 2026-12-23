# Policy as Code for Confluent Kafka

Non-compliant Kafka infrastructure is stopped in the pull request, before it reaches a cluster.

Kafka clusters and topics are declared as [Confluent for Kubernetes](https://docs.confluent.io/operator/current/overview.html) manifests. On every pull request, OPA/Conftest checks them against enterprise mandates written in Rego.

**[Portfolio and demo video](https://surath-majumdar.github.io/#kafka-pac)** (recorded before the December 2026 schema corrections described below, so some rule details may differ)

## How the gate works

```mermaid
flowchart LR
    A[Pull request] --> B[Schema check<br/>Kubeconform]
    B --> C[Policy unit tests<br/>Conftest verify]
    C --> D[Good manifests<br/>must pass]
    D --> E[Rogue manifests<br/>must be denied]
    E --> F[Green build]
```

A green build proves both directions: good manifests pass **and** bad ones are blocked. If a rule silently stops working, the build turns red.

## What is enforced

| Mandate | Applies to | Rule |
|---|---|---|
| High availability | Kafka, KRaft | At least 3 replicas |
| Encrypted storage | Kafka, KRaft | `gp3-encrypted` storage class |
| AWS identity (IRSA) | Kafka, KRaft, ServiceAccount | Dedicated ServiceAccount with a valid IAM role ARN |
| Node separation | Kafka, KRaft | Hard pod anti-affinity per node |
| Multi-AZ spread | Kafka, KRaft | Hard topology spread across zones |
| Rack awareness | Kafka | `rackAssignment` uses the zone label |
| Region restriction | Kafka, KRaft | Hard node affinity to `us-west-2` |
| Topic partitions | KafkaTopic | Exactly 6, unless an approved change request allows more |

The full specification is in [PS_Recommendations.md](PS_Recommendations.md).

## Change approval: ClickOps and GitOps together

In most enterprises, automation does not replace the change process. The two run side by side: a person approves a change request in ServiceNow (ClickOps), and the change itself is delivered through Git (GitOps).

This project shows that relationship. A topic that needs more than the standard partitions must reference its change request:

```yaml
metadata:
  annotations:
    governance.confluent.io/approved-ticket: "CHG-00015"
```

The gate allows the exception only for an approved ticket, and only at the approved size.

ServiceNow is **simulated** here. The pipeline step stands in for the API call, and the approved ticket is mocked in `topics.rego`, which marks where the real call would go.

## Repository layout

| Path | Contents |
|---|---|
| `policy_enforcement/` | Rego rules and their unit tests |
| `policy_mandates/` | Limits as data, so a limit changes without touching a rule |
| `manifests/` | Compliant examples, plus `rogue-*` files that must be denied |
| `scripts/verify_gate.sh` | The full check, identical locally and in CI |

## Run it

```bash
brew install conftest kubeconform jq
./scripts/verify_gate.sh
```

To see the violations for one file:

```bash
conftest test manifests/rogue-cluster.yaml -p policy_enforcement/ --data policy_mandates/
```

## Lesson learned: a policy that never fires looks like a policy that passes

An early version checked `spec.partitions`. The real Confluent field is `spec.partitionCount`. Rego skips a rule when a field is undefined, so every topic passed. The unit tests passed too, because their mock data had the same wrong name.

Three safeguards now prevent that:

1. **Schema validation** rejects any field that does not exist in the Confluent API.
2. **Rules fail closed**: a missing field, or missing mandate data, is a violation.
3. **CI requires rogue manifests to be denied**, resource by resource.

## Known gaps

- The gate checks that a workload names a ServiceAccount, and that ServiceAccounts in the manifests have a valid role. It does not check that the two match, or that the IAM role exists.
- Pod label selectors are not checked against the labels of the running pods.
- The instance type and EBS encryption values in `aws_config.json` are recorded but not enforced here. They belong to the infrastructure layer.
- `mock-gp3-encrypted.yaml` is a local stand-in for the storage class and does not encrypt anything.
- Enforcement happens in CI. There is no admission controller to block a direct `kubectl apply`.
