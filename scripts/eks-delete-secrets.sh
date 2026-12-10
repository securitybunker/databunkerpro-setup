#!/bin/bash

# Deletes the Databunker Pro secrets so that Helm generates new ones. For test installs only.
# Usage: ./eks-delete-secrets.sh [namespace] [release name]

NAMESPACE=${1:-default}
RELEASE_NAME=${2:-databunkerpro}

echo "Regenerating secrets for release: $RELEASE_NAME in namespace: $NAMESPACE"

CONTEXT=$(kubectl config current-context) || exit 1

echo ""
echo "WARNING: this deletes the wrapping key and the database and Redis passwords."
echo "An existing vault will NOT open without the old wrapping key."
echo "  Cluster:   $CONTEXT"
echo "  Namespace: $NAMESPACE"
echo "  Secrets:   ${RELEASE_NAME}-db, ${RELEASE_NAME}-redis, ${RELEASE_NAME}-wrapping-key"
read -r -p "Type 'delete' to continue: " ANSWER
if [ "$ANSWER" != "delete" ]; then
  echo
  echo "Aborted, nothing was deleted."
  exit 1
fi

# Delete existing secrets
echo "Deleting existing secrets..."
kubectl delete secret --context "$CONTEXT" -n "$NAMESPACE" "${RELEASE_NAME}-db" 2>/dev/null || echo "DB secret not found"
kubectl delete secret --context "$CONTEXT" -n "$NAMESPACE" "${RELEASE_NAME}-redis" 2>/dev/null || echo "Redis secret not found"
kubectl delete secret --context "$CONTEXT" -n "$NAMESPACE" "${RELEASE_NAME}-wrapping-key" 2>/dev/null || echo "Wrapping key secret not found"

echo "Secrets deleted. Now upgrade the Helm release to regenerate them:"
echo "helm upgrade --install $RELEASE_NAME ./helm/databunkerpro -n $NAMESPACE"

# Optional: Show the new secrets after upgrade
echo ""
echo "After upgrading, you can check the new secrets with:"
echo "kubectl get secrets -n $NAMESPACE | grep $RELEASE_NAME"

