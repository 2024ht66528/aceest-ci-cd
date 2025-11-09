#!/usr/bin/env bash
set -euo pipefail
: "${IMAGE:?Need IMAGE}"
: "${NAMESPACE:=aceest}"
: "${STRATEGY:=rolling}"
TAG="${TAG:-$(echo "${IMAGE}" | awk -F: '{print $2}') }"
echo "Deploying strategy=${STRATEGY} image=${IMAGE} namespace=${NAMESPACE} tag=${TAG}"
kubectl get ns "${NAMESPACE}" >/dev/null 2>&1 || kubectl apply -f k8s/namespace.yaml
if [[ "${STRATEGY}" == "rolling" ]]; then
  export IMAGE TAG
  envsubst < k8s/deployment-rolling.yaml | kubectl apply -f -
  kubectl apply -f k8s/service.yaml
  kubectl -n "${NAMESPACE}" rollout status deploy/aceest-deploy --timeout=120s
elif [[ "${STRATEGY}" == "blue-green" ]]; then
  export IMAGE TAG
  envsubst < k8s/blue-green/deployment-blue.yaml | kubectl apply -n "${NAMESPACE}" -f -
  envsubst < k8s/blue-green/deployment-green.yaml | kubectl apply -n "${NAMESPACE}" -f -
  kubectl apply -f k8s/blue-green/service-bluegreen.yaml
elif [[ "${STRATEGY}" == "canary" ]]; then
  export IMAGE_STABLE="${IMAGE_STABLE:-$IMAGE}"
  export IMAGE_CANARY="${IMAGE_CANARY:-$IMAGE}"
  export TAG_STABLE="${TAG_STABLE:-${TAG}}"
  export TAG_CANARY="${TAG_CANARY:-${TAG}}"
  envsubst < k8s/canary/deployment-stable.yaml | kubectl apply -f -
  envsubst < k8s/canary/deployment-canary.yaml | kubectl apply -f -
  kubectl apply -f k8s/canary/service-canary.yaml
elif [[ "${STRATEGY}" == "ab-testing" ]]; then
  kubectl apply -f k8s/service.yaml
  kubectl apply -f k8s/ab-testing/ingress-ab-testing.yaml
else
  echo "Unknown strategy: ${STRATEGY}" >&2
  exit 1
fi