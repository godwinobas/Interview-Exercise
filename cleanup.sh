#!/bin/bash
set -e

# -----------------------------
# Variables
# -----------------------------
EKS_CLUSTER_NAME="xyz-demo-cluster"
EKS_PROFILE="eks-admin"
EKS_REGION="us-east-1"
KUBE_CONTEXT="eks-admin"

echo "=========================================="
echo "XYZ Demo App - Cleanup Script"
echo "=========================================="
echo ""

# -----------------------------
# Step 1: Delete Kubernetes resources
# -----------------------------
echo "Step 1: Deleting Kubernetes resources..."
if kubectl get deployment xyz-demo --context $KUBE_CONTEXT &>/dev/null; then
  kubectl delete -f k8s/deployment.yaml --context $KUBE_CONTEXT || true
  echo "✓ Deployment deleted"
else
  echo "  Deployment not found, skipping..."
fi

if kubectl get service xyz-demo-service --context $KUBE_CONTEXT &>/dev/null; then
  kubectl delete -f k8s/service.yaml --context $KUBE_CONTEXT || true
  echo "✓ Service deleted"
else
  echo "  Service not found, skipping..."
fi

# Wait a bit for resources to be cleaned up
echo "Waiting for resources to be fully deleted..."
sleep 5

# -----------------------------
# Step 2: Check if cluster exists and ask for confirmation
# -----------------------------
echo ""
echo "Step 2: Checking EKS cluster status..."
CLUSTER_EXISTS=$(aws eks describe-cluster \
  --name $EKS_CLUSTER_NAME \
  --region $EKS_REGION \
  --profile $EKS_PROFILE \
  --query "cluster.status" \
  --output text 2>/dev/null || echo "MISSING")

if [ "$CLUSTER_EXISTS" == "MISSING" ]; then
  echo "  Cluster does not exist. Nothing to destroy."
else
  echo "  Cluster found with status: $CLUSTER_EXISTS"
  echo ""
  echo "⚠️  WARNING: This will destroy the EKS cluster and all infrastructure!"
  echo "   This action cannot be undone."
  echo ""
  read -p "Do you want to destroy the EKS cluster? (yes/no): " confirm
  
  if [ "$confirm" = "yes" ]; then
    echo ""
    echo "Step 3: Destroying infrastructure with Terraform..."
    cd infra
    terraform destroy -auto-approve
    cd ..
    echo "✓ Infrastructure destroyed"
  else
    echo "  Skipping infrastructure destruction."
  fi
fi

echo ""
echo "=========================================="
echo "Cleanup complete!"
echo "=========================================="

