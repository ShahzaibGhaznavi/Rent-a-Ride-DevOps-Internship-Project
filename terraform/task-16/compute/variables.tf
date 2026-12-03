variable "aws_region" {
  type    = string
  default = "ap-south-1"
}

variable "project_name" {
  type    = string
  default = "rent-a-ride-task16"
}

variable "allowed_ssh_cidr" {
  description = "Your public IP in CIDR format, e.g. 203.0.113.10/32"
  type        = string
}

variable "public_key_path" {
  description = "Path to your SSH public key"
  type        = string
}

variable "bastion_instance_type" {
  type    = string
  default = "t3.micro"
}

variable "private_instance_type" {
  type    = string
  default = "t3.medium"
}
