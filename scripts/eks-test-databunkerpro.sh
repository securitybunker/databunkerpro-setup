#!/bin/bash

# Test script to validate DataBunker PostgreSQL connection
# Run this after deploying the Helm chart

echo "Testing DataBunker PostgreSQL connection..."

# Get the namespace (default if not specified)
NAMESPACE=${1:-default}

echo "Using namespace: $NAMESPACE"

# Check if PostgreSQL pod is running
echo "Checking PostgreSQL pod status..."
kubectl get pods -n $NAMESPACE -l app.kubernetes.io/component=postgresql

# Check if DataBunker pod is running
echo "Checking DataBunker pod status..."
kubectl get pods -n $NAMESPACE -l app.kubernetes.io/component=databunkerpro

# Check PostgreSQL logs
echo "Checking PostgreSQL logs..."
kubectl logs -n $NAMESPACE -l app.kubernetes.io/component=postgresql --tail=20

# Check DataBunker logs
echo "Checking DataBunker logs..."
kubectl logs -n $NAMESPACE -l app.kubernetes.io/component=databunkerpro --tail=20

# Test PostgreSQL connection from within the cluster
echo "Testing PostgreSQL connection..."
kubectl run postgres-test --rm -i --restart=Never --image=postgres:16 -- psql -h databunkerpro-postgresql -U bunkeruser -d databunkerdb -c "SELECT version();"

echo "Test completed!"

