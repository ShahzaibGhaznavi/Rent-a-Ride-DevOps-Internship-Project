terraform {
  backend "s3" {
    bucket         = "rent-a-ride-task21-tfstate-332730082659"
    key            = "task-21/terraform.tfstate"
    region         = "ap-south-1"
    encrypt        = true
    dynamodb_table = "rent-a-ride-task21-tf-locks"
  }
}
