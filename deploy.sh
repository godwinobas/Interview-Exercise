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
# Prerequisites Check
# -----------------------------
echo "=========================================="
echo "XYZ Demo App - Deployment Script"
echo "=========================================="
echo ""
echo "Checking prerequisites..."

# Check required commands
MISSING_TOOLS=()

command -v docker >/dev/null 2>&1 || MISSING_TOOLS+=("docker")
command -v aws >/dev/null 2>&1 || MISSING_TOOLS+=("aws-cli")
command -v terraform >/dev/null 2>&1 || MISSING_TOOLS+=("terraform")
command -v kubectl >/dev/null 2>&1 || MISSING_TOOLS+=("kubectl")
command -v node >/dev/null 2>&1 || MISSING_TOOLS+=("node")
command -v npm >/dev/null 2>&1 || MISSING_TOOLS+=("npm")

if [ ${#MISSING_TOOLS[@]} -ne 0 ]; then
  echo "❌ Missing required tools: ${MISSING_TOOLS[*]}"
  echo "Please install the missing tools and try again."
  exit 1
fi

# Check Docker is running
if ! docker info >/dev/null 2>&1; then
  echo "❌ Docker is not running. Please start Docker and try again."
  exit 1
fi

# Check AWS credentials
if ! aws sts get-caller-identity --profile $EKS_PROFILE >/dev/null 2>&1; then
  echo "❌ AWS credentials not configured for profile '$EKS_PROFILE'"
  echo "Please run: aws configure --profile $EKS_PROFILE"
  exit 1
fi

# Check Terraform variables file exists
if [ ! -f "infra/terraform.tfvars" ]; then
  echo "❌ Terraform variables file not found: infra/terraform.tfvars"
  echo "Please create it with your VPC and subnet configuration."
  exit 1
fi

# Check Docker login (warn if not logged in, but don't fail)
if ! docker info | grep -q "Username"; then
  echo "⚠️  Warning: Docker may not be logged into DockerHub"
  echo "   If docker push fails, run: docker login"
fi

echo "✓ All prerequisites met"
echo ""

# -----------------------------
# Step 1: Build Docker image
# -----------------------------
echo "Building Docker image..."
docker build -t $DOCKER_IMAGE:latest ./app

# -----------------------------
# Step 2: Push Docker image to DockerHub
# -----------------------------
echo "Pushing Docker image to DockerHub..."
docker push $DOCKER_IMAGE:latest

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
  cd infra
  terraform init
  terraform apply -auto-approve
  cd ..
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
# Step 7: Install test dependencies and run automated tests
# -----------------------------
echo "Installing test dependencies..."
npm install --silent 2>/dev/null || echo "Note: npm install failed, assuming dependencies are already installed"
echo "Running automated tests..."
node test.js

# -----------------------------
# Step 8: Show service URL
# -----------------------------
echo ""
echo "Waiting for LoadBalancer to be ready (this may take 2-5 minutes)..."
SERVICE_URL=""
MAX_WAIT=300  # 5 minutes
ELAPSED=0

while [ -z "$SERVICE_URL" ] && [ $ELAPSED -lt $MAX_WAIT ]; do
  SERVICE_URL=$(kubectl get svc xyz-demo-service --context $KUBE_CONTEXT -o jsonpath='{.status.loadBalancer.ingress[0].hostname}' 2>/dev/null || echo "")
  if [ -z "$SERVICE_URL" ]; then
    echo "  Still waiting for LoadBalancer... ($ELAPSED seconds)"
    sleep 10
    ELAPSED=$((ELAPSED + 10))
  fi
done

echo ""
echo "=========================================="
if [ -n "$SERVICE_URL" ]; then
  echo "✅ Deployment complete!"
  echo "=========================================="
  echo ""
  echo "Access your application at:"
  echo "  http://$SERVICE_URL"
  echo ""
  echo "Test it with:"
  echo "  curl http://$SERVICE_URL"
  echo ""
else
  echo "⚠️  Deployment complete, but LoadBalancer URL not ready yet"
  echo "=========================================="
  echo ""
  echo "Check status with:"
  echo "  kubectl get svc xyz-demo-service --context $KUBE_CONTEXT"
  echo ""
fi