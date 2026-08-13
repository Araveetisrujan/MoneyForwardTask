#!/usr/bin/env bash
set -euo pipefail

NAMESPACE="ml-dev"
RELEASE="ml-api-dev"
CHART="charts/ml-api"

helm lint "$CHART"

helm upgrade --install "$RELEASE" "$CHART" \
  -f "$CHART/values-dev.yaml" \
  --namespace "$NAMESPACE" \
  --create-namespace

kubectl rollout status deployment/"$RELEASE-ml-api" \
  --namespace "$NAMESPACE" \
  --timeout=120s

echo "Run:"
echo "kubectl port-forward -n $NAMESPACE svc/$RELEASE-ml-api 8080:80"
echo "curl http://127.0.0.1:8080/health"
