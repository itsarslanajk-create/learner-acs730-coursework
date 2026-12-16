#!/usr/bin/env bash
# create-cluster.sh -- (re)build the final-project kind cluster and mint the
# least-privilege kubeconfig the pipeline deploys with. The cluster lives in
# Docker on the workstation and does not survive a stop/start, so run this
# after every workstation restart. Run from the repository root.
set -euo pipefail
CLUSTER="final"
NS="final"
SA="final-deployer"
CONF="$HOME/.kube/final-deployer.conf"
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"

# Port 30080 can only be bound by one cluster at a time.
for c in $(kind get clusters 2>/dev/null); do
  echo "==> Deleting existing cluster: $c"
  kind delete cluster --name "$c"
done

echo "==> Creating the $CLUSTER cluster"
kind create cluster --config final-project/kind-cluster.yaml
kubectl config use-context "kind-$CLUSTER" >/dev/null

# Namespace first: kubectl applies a folder in filename order.
kubectl apply -f final-project/k8s/namespace.yaml
kubectl apply -f final-project/k8s/rbac.yaml

echo "==> Minting $CONF for the $SA ServiceAccount"
TOKEN="$(kubectl -n "$NS" create token "$SA" --duration=48h)"
mkdir -p "$HOME/.kube"
kubectl config view --minify --raw > "$CONF"
chmod 600 "$CONF"
KUBECONFIG="$CONF" kubectl config unset users >/dev/null
KUBECONFIG="$CONF" kubectl config set-credentials "$SA" --token="$TOKEN" >/dev/null
KUBECONFIG="$CONF" kubectl config set-context --current --user="$SA" --namespace="$NS" >/dev/null

echo -n "deployer can patch deployments in $NS: "; KUBECONFIG="$CONF" kubectl auth can-i patch deployments -n "$NS" || true
echo -n "deployer can read secrets in $NS:      "; KUBECONFIG="$CONF" kubectl auth can-i get secrets -n "$NS" || true
echo -n "deployer can delete namespaces:        "; KUBECONFIG="$CONF" kubectl auth can-i delete namespaces || true
echo "==> Done. The next pipeline run deploys the API."
