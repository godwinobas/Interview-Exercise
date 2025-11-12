variable "region" {
  description = "AWS region to deploy resources in"
  type        = string
}

variable "profile" {
    description = "AWS profile to use for deployment"
    type      = string
}

variable "vpc_id" {
  description = "ID of the existing VPC to deploy EKS into"
  type        = string
}

variable "subnets" {
  description = "List of subnet IDs to use for the EKS cluster"
  type        = list(string)
}
