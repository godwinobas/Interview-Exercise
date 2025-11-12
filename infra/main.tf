#########################################
# Provider Configuration
#########################################
provider "aws" {
  region = var.region
  profile = var.profile
}

#########################################
# EKS Cluster
#########################################
module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "~> 20.0" # compatible with your simple syntax

  cluster_name    = "xyz-demo-cluster"
  cluster_version = "1.30"

  vpc_id     = var.vpc_id
  subnet_ids = var.subnets  # must match the variable name in variables.tf

  eks_managed_node_groups = {
    default = {
      desired_size  = 2
      max_size      = 3
      min_size      = 1
      instance_types = ["t3.micro"]
    }
  }
}

#########################################
# Outputs
#########################################
output "cluster_name" {
  value = module.eks.cluster_name
}
