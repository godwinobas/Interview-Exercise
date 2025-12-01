#!/bin/bash
set -e

# -----------------------------
# Step 0: Variables
# -----------------------------
EKS_CLUSTER_NAME="xyz-demo-cluster"
EKS_PROFILE="eks-admin"
EKS_REGION="us-east-1"
KUBE_CONTEXT="eks-admin"
DOCKER_IMAGE="godwinobas/xyz-demo"

# -----------------------------
# Step 1: Build Docker image
# -----------------------------
echo "Building Docker image..."
docker build -t $DOCKER_IMAGE ./app

# -----------------------------
# Step 2: Push Docker image to DockerHub
# -----------------------------
echo "Pushing Docker image to DockerHub..."
docker push $DOCKER_IMAGE

# -----------------------------
# Step 3: Check if EKS cluster exists
# -----------------------------
echo "Checking if EKS cluster '$EKS_CLUSTER_NAME' exists..."
CLUSTER_EXISTS=$(aws eks describe-cluster \
  --name $EKS_CLUSTER_NAME \
  --region $EKS_REGION \
  --profile $EKS_PROFILE \
  --query "cluster.status" \
  --output text 2>/dev/null || echo "MISSING")

if [ "$CLUSTER_EXISTS" == "MISSING" ]; then
  echo "Cluster does not exist. Running Terraform to create it..."
  terraform init
  terraform apply -auto-approve
else
  echo "Cluster exists with status: $CLUSTER_EXISTS. Skipping Terraform apply."
fi

# -----------------------------
# Step 4: Update kubeconfig
# -----------------------------
echo "Updating kubeconfig..."
aws eks update-kubeconfig \
  --name $EKS_CLUSTER_NAME \
  --region $EKS_REGION \
  --profile $EKS_PROFILE \
  --alias $KUBE_CONTEXT

# -----------------------------
# Step 5: Deploy app to Kubernetes
# -----------------------------
echo "Deploying Kubernetes manifests..."
kubectl apply -f k8s/deployment.yaml --context $KUBE_CONTEXT
kubectl apply -f k8s/service.yaml --context $KUBE_CONTEXT

# -----------------------------
# Step 6: Wait for pods
# -----------------------------
echo "Waiting for pods to be ready..."
kubectl wait --for=condition=ready pod -l app=xyz-demo --timeout=120s --context $KUBE_CONTEXT

# -----------------------------
# Step 7: Run automated tests
# -----------------------------
echo "Running automated tests..."
node test.js

# -----------------------------
# Step 8: Show service URL
# -----------------------------
SERVICE_URL=$(kubectl get svc xyz-demo-service --context $KUBE_CONTEXT -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')
echo "Deployment complete! Access your app at: http://$SERVICE_URL"