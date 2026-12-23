#!/usr/bin/env bash
# Proves the gate works in both directions:
#   compliant manifests must PASS and every rogue resource must be DENIED.
# Needs: conftest, kubeconform, jq
set -euo pipefail
cd "$(dirname "$0")/.."

POLICY=(-p policy_enforcement/ --data policy_mandates/)
COMPLIANT=(manifests/golden-cluster.yaml manifests/topics.yaml manifests/mock-gp3-encrypted.yaml)
ROGUE=(manifests/rogue-cluster.yaml manifests/rogue-topics.yaml)

# Confluent CRD schemas, pinned to a commit so results are reproducible
CRD_COMMIT=949aa8790a8382b195262b7b0655f7c91989fb62
CRD_SCHEMAS="https://raw.githubusercontent.com/datreeio/CRDs-catalog/${CRD_COMMIT}/{{.Group}}/{{.ResourceKind}}_{{.ResourceAPIVersion}}.json"

echo "== 1. Schema: every field must exist in the real Kubernetes/Confluent API"
kubeconform -strict -summary -kubernetes-version 1.31.0 \
  -schema-location default -schema-location "$CRD_SCHEMAS" \
  "${COMPLIANT[@]}" "${ROGUE[@]}"

echo "== 2. Policy unit tests"
conftest verify "${POLICY[@]}"

echo "== 3. Compliant manifests must pass"
conftest test "${COMPLIANT[@]}" "${POLICY[@]}"

echo "== 4. Every rogue resource must be denied"
for file in "${ROGUE[@]}"; do
  # Split the file so one denied resource cannot hide another that slipped through
  work=$(mktemp -d)
  awk -v dir="$work" 'BEGIN{n=1} /^---[[:space:]]*$/{n++; next} {print > (dir "/" n ".yaml")}' "$file"
  for doc in "$work"/*.yaml; do
    name=$(awk '$1=="kind:"&&!k{k=$2} $1=="name:"&&!n{n=$2} END{print k "/" n}' "$doc")
    # conftest exits 1 on a denial, so read the result, not the exit code
    result=$(conftest test "$doc" "${POLICY[@]}" --output json || true)
    denied=$(jq '[.[].failures // [] | length] | add // 0' <<<"$result")
    if [ "${denied:-0}" -eq 0 ]; then
      echo "GATE BROKEN: $name in $file was not denied"
      exit 1
    fi
    echo "DENIED as expected: $name ($denied violations)"
  done
done

echo "Gate verified."
