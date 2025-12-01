# XYZ Demo App - Cloud Migration Demo

## Overview

This project demonstrates a **complete cloud-native solution** for XYZ's infrastructure challenges. It addresses their key pain points:

- **Fast Environment Provisioning**: Infrastructure as Code (Terraform) provisions a production-ready EKS cluster in ~15-20 minutes
- **Zero-Downtime Deployments**: Kubernetes rolling updates ensure continuous availability
- **Environment Consistency**: Containerized application runs identically across dev, staging, and production
- **Automated Testing**: Built-in validation ensures deployments are successful

The application is a Node.js REST API that returns a static message with the current timestamp, deployed on **AWS EKS (Kubernetes)** using **Terraform** for infrastructure provisioning and **Kubernetes manifests** for application deployment.

## Architecture

- **Application**: Node.js/Express REST API containerized with Docker
- **Infrastructure**: AWS EKS cluster provisioned via Terraform
- **Deployment**: Kubernetes manifests (Deployment + LoadBalancer Service)
- **Automation**: Single-command deployment script with automated testing
- **Security**: EKS endpoint restricted to deployer's public IP (auto-detected)

## Prerequisites

Before running the deployment, ensure you have:

- **Node.js** >= 20 and **npm**
- **Docker** installed and running (with DockerHub account configured)
- **AWS CLI** configured with a profile (default: `eks-admin`)
- **Terraform** >= 1.5
- **kubectl** installed
- **AWS Account** with:
  - Existing VPC and subnets (configured in `infra/terraform.tfvars`)
  - IAM permissions to create EKS clusters, EC2 instances, and related resources
  - DockerHub account for pushing images

### Quick Prerequisite Check

```bash
# Verify all tools are installed
node --version    # Should be >= 20
docker --version
aws --version
terraform --version
kubectl version --client
```

## Quick Start (Single Command Deployment)

**To deploy everything with one command:**

```bash
./deploy.sh
```

This script will:
1. Build and push the Docker image to DockerHub
2. Check if EKS cluster exists, create it if needed (via Terraform)
3. Update kubectl configuration
4. Deploy the application to Kubernetes
5. Wait for pods to be ready
6. Run automated tests to validate the deployment
7. Display the service URL

**The script will output the LoadBalancer URL at the end.** Use it to access your application.

### Manual Deployment (Alternative)

If you prefer step-by-step control:

<details>
<summary>Click to expand manual deployment steps</summary>

#### 1. Build & Push Docker Image
```bash
cd app
docker build -t godwinobas/xyz-demo:latest .
docker push godwinobas/xyz-demo:latest
cd ..
```

#### 2. Configure Terraform Variables
Edit `infra/terraform.tfvars` with your AWS VPC and subnet IDs:
```hcl
region  = "us-east-1"
profile = "eks-admin"
vpc_id  = "vpc-xxxxxxxxx"
subnets = ["subnet-xxxxx", "subnet-yyyyy", "subnet-zzzzz"]
```

#### 3. Provision EKS Cluster
```bash
cd infra
terraform init
terraform apply -auto-approve
cd ..
```

#### 4. Deploy Application
```bash
# Update kubeconfig
aws eks update-kubeconfig --name xyz-demo-cluster --region us-east-1 --profile eks-admin --alias eks-admin

# Deploy manifests
kubectl apply -f k8s/deployment.yaml --context eks-admin
kubectl apply -f k8s/service.yaml --context eks-admin
```

#### 5. Verify Deployment
```bash
# Get service URL
kubectl get svc xyz-demo-service --context eks-admin

# Test the endpoint
curl http://<LOAD_BALANCER_URL>
```

#### 6. Run Tests
```bash
npm install
npm test
```

</details>

## Testing

The project includes automated tests that validate:
- All pods are running and ready
- LoadBalancer service has an external URL
- HTTP endpoint returns correct JSON response

Run tests manually:
```bash
npm install
npm test
```

Or use the test script directly:
```bash
node test.js
```

### Expected Response

```json
{
  "message": "Automate all the things!",
  "timestamp": 1529729125,
  "datetime": "2024-01-15T10:30:25.000Z"
}
```

## Cleanup

**To tear down everything:**

```bash
./cleanup.sh
```

This will:
1. Delete Kubernetes resources (deployment and service)
2. Destroy the EKS cluster and all infrastructure (via Terraform)

**Or manually:**

```bash
# Delete Kubernetes resources
kubectl delete -f k8s/deployment.yaml -f k8s/service.yaml --context eks-admin

# Destroy infrastructure
cd infra
terraform destroy -auto-approve
```

## Configuration

### Terraform Variables

Edit `infra/terraform.tfvars` to configure:
- AWS region and profile
- VPC ID and subnet IDs
- EKS cluster settings (auto-detected in `main.tf`)

### Kubernetes Configuration

- **Deployment**: `k8s/deployment.yaml` - 2 replicas, resource limits, readiness probe
- **Service**: `k8s/service.yaml` - LoadBalancer type, exposes port 80

### Docker Image

Update `deploy.sh` to change the Docker image name/tag if needed.

## Design Decisions

### Why Kubernetes?
- **Zero-downtime deployments**: Rolling updates ensure continuous availability
- **Auto-scaling**: Can scale based on demand
- **Self-healing**: Automatically restarts failed containers
- **Portability**: Runs on any cloud provider

### Why Terraform?
- **Infrastructure as Code**: Version-controlled, repeatable infrastructure
- **State Management**: Tracks infrastructure changes
- **Multi-cloud**: Can adapt to other cloud providers

### Why EKS?
- **Managed Kubernetes**: AWS handles control plane management
- **AWS Integration**: Seamless integration with AWS services
- **Production-ready**: Enterprise-grade security and reliability

### Security Features
- EKS endpoint restricted to deployer's public IP (auto-detected via Terraform)
- Resource limits prevent resource exhaustion
- Readiness probes ensure only healthy pods receive traffic

## Project Structure

```
.
├── app/                    # Application code
│   ├── Dockerfile         # Container definition
│   ├── index.js           # Express server
│   └── package.json       # Node.js dependencies
├── infra/                 # Infrastructure as Code
│   ├── main.tf           # EKS cluster definition
│   ├── variables.tf      # Variable declarations
│   └── terraform.tfvars  # Configuration (edit this!)
├── k8s/                   # Kubernetes manifests
│   ├── deployment.yaml   # Application deployment
│   └── service.yaml      # LoadBalancer service
├── deploy.sh             # Single-command deployment
├── cleanup.sh            # Single-command teardown
├── test.js               # Automated tests
└── README.md            # This file
```

## Troubleshooting

### Docker Push Fails
- Ensure you're logged into DockerHub: `docker login`
- Verify your DockerHub username matches the image name in `deploy.sh`

### Terraform Apply Fails
- Check AWS credentials: `aws sts get-caller-identity --profile eks-admin`
- Verify VPC and subnet IDs in `infra/terraform.tfvars` exist in your AWS account
- Ensure you have IAM permissions for EKS, EC2, VPC operations

### Pods Not Starting
- Check pod status: `kubectl get pods --context eks-admin`
- View pod logs: `kubectl logs <pod-name> --context eks-admin`
- Verify image exists: `docker pull godwinobas/xyz-demo:latest`

### LoadBalancer Not Getting IP
- AWS LoadBalancers can take 2-5 minutes to provision
- Check service status: `kubectl get svc xyz-demo-service --context eks-admin -w`

## License

See LICENSE file for details.
