# XYZ Demo App

## Overview
This is a Node.js REST API that returns a static message with the current timestamp.  
It is deployed on a Kubernetes cluster (AWS EKS) using Terraform and Kubernetes manifests.

## Prerequisites
- Node.js >= 20
- npm
- Docker + DockerHub account
- AWS CLI configured with profile
- Terraform >= 1.5
- kubectl
- jq (for optional testing)

## Setup & Deployment

### 1. Build & push Docker image
```bash
cd app
docker build -t godwinobas/xyz-demo:latest .
docker push godwinobas/xyz-demo:latest

### 2. Provision EKS cluster
cd infra
terraform init
terraform apply -auto-approve

### 3. Deploy app to Kubernetes
cd k8s
kubectl apply -f deployment.yaml --context eks-admin
kubectl apply -f service.yaml --context eks-admin

### 4. Verify deployment
kubectl get svc xyz-demo-service --context eks-admin

### Then test:
curl http://a654f5e88c3864b1f9d8c991fc168488-981241635.us-east-1.elb.amazonaws.com


### Expected response:
{
  "message": "Automate all the things!",
  "timestamp": 1762876199
}

### 5. Cleanup
kubectl delete -f k8s/deployment.yaml -f k8s/service.yaml --context eks-admin
cd infra
terraform destroy -auto-approve
