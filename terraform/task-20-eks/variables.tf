variable "aws_region" {
  description = "AWS region for EKS infrastructure"
  type        = string
  default     = "ap-south-1"
}

variable "project_name" {
  description = "Project name for resource naming"
  type        = string
  default     = "rent-a-ride-task20"
}

variable "vpc_cidr" {
  description = "Dedicated EKS VPC CIDR"
  type        = string
  default     = "10.30.0.0/16"
}

variable "availability_zones" {
  description = "Availability zones for EKS networking"
  type        = list(string)
  default     = ["ap-south-1a", "ap-south-1b"]
}

variable "cluster_name" {
  description = "EKS cluster name"
  type        = string
  default     = "rent-a-ride-eks"
}

variable "kubernetes_version" {
  description = "EKS Kubernetes version; confirm AWS regional support before deployment"
  type        = string
  default     = "1.37"
}

variable "node_instance_type" {
  description = "EKS managed node instance type"
  type        = string
  default     = "t3.medium"
}

variable "desired_nodes" {
  type    = number
  default = 2
}

variable "min_nodes" {
  type    = number
  default = 2
}

variable "max_nodes" {
  type    = number
  default = 3
}
