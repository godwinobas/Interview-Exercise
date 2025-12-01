#########################################
# Provider Configuration
#########################################
provider "aws" {
  region  = var.region
  profile = var.profile
}

#########################################
# Fetch current public IP address
#########################################
data "http" "current_ip" {
  url = "https://api.ipify.org?format=text"

  # Optional: retry logic
  request_headers = {
    Accept = "text/plain"
  }
}

locals {
  # Get the current public IP and format it as a CIDR block
  current_ip_cidr = "${chomp(data.http.current_ip.response_body)}/32"
}

#########################################
# EKS Cluster
#########################################
module "eks" {
  source                                   = "terraform-aws-modules/eks/aws"
  version                                  = "~> 20.0"
  enable_cluster_creator_admin_permissions = true

  cluster_name    = "xyz-demo-cluster"
  cluster_version = "1.30"

  vpc_id     = var.vpc_id
  subnet_ids = var.subnets

  # Public endpoint configuration restricted to current public IP (auto-detected)
  cluster_endpoint_public_access       = true
  cluster_endpoint_private_access      = false
  cluster_endpoint_public_access_cidrs = [local.current_ip_cidr]

  eks_managed_node_groups = {
    default = {
      desired_size   = 2
      max_size       = 3
      min_size       = 1
      instance_types = ["t3.micro"]
    }
  }
}

#########################################
# Outputs
#########################################
output "cluster_name" {
  value       = module.eks.cluster_name
  description = "Name of the EKS cluster"
}

output "current_ip_cidr" {
  value       = local.current_ip_cidr
  description = "Current public IP address (CIDR format) used for EKS endpoint access"
}
