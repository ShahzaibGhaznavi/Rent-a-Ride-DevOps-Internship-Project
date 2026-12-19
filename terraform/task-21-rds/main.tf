resource "aws_db_subnet_group" "rds" {
  name = "rent-a-ride-task21-db-subnet"
  subnet_ids = [
    "subnet-0f079f0e6d7be2223",
    "subnet-07ffc78f17854b6b5"
  ]

  tags = {
    Name  = "rent-a-ride-task21-db-subnet"
    Task  = "Task-21"
    Owner = "Rent-a-Ride"
  }
}

resource "aws_security_group" "rds" {
  name        = "rent-a-ride-task21-terraform-sg"
  description = "Restricted MySQL access for Task 21 Terraform RDS"
  vpc_id      = "vpc-071bd3d0d2b9e1dbe"

  ingress {
    description = "MySQL access from current public IP only"
    from_port   = 3306
    to_port     = 3306
    protocol    = "tcp"
    cidr_blocks = ["39.38.103.20/32"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "rent-a-ride-task21-terraform-sg"
    Task = "Task-21"
  }
}

resource "aws_db_instance" "rds" {
  identifier        = "rent-a-ride-task21-terraform"
  engine            = "mysql"
  engine_version    = "8.4.13"
  instance_class    = "db.t3.micro"
  allocated_storage = 20
  storage_type      = "gp3"

  db_name  = "rentaride"
  username = "dbadmin"

  manage_master_user_password = true

  db_subnet_group_name   = aws_db_subnet_group.rds.name
  vpc_security_group_ids = [aws_security_group.rds.id]

  publicly_accessible = true
  multi_az            = false

  storage_encrypted          = true
  backup_retention_period    = 1
  deletion_protection        = false
  skip_final_snapshot        = true
  apply_immediately          = true
  auto_minor_version_upgrade = true

  performance_insights_enabled = false
  monitoring_interval          = 0

  tags = {
    Name = "rent-a-ride-task21-terraform"
    Task = "Task-21"
  }
}
