#!/usr/bin/env bash
set -euo pipefail

helm lint charts/ml-api

for env in dev staging prod; do
  helm template "ml-api-$env" charts/ml-api \
    -f "charts/ml-api/values-$env.yaml" \
    --namespace "ml-$env" >/dev/null
done

echo "All Helm validation checks passed."
