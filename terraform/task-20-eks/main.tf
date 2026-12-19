provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project   = var.project_name
      Task      = "Task-20"
      ManagedBy = "Terraform"
    }
  }
}
