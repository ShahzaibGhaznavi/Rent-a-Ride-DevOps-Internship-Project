
terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

# ============================================================
# PROVIDERS
# ============================================================

provider "aws" {
  region = "ap-south-1"
}

provider "aws" {
  alias  = "us_east_1"
  region = "us-east-1"
}

# ============================================================
# VARIABLES
# ============================================================

variable "domain_name" {
  description = "Root domain name. Keep empty until domain purchase."
  type        = string
  default     = ""
}

variable "create_route53_zone" {
  description = "Enable Route53 and ACM when a domain is configured."
  type        = bool
  default     = true
}

variable "vpc_id" {
  description = "VPC containing the existing Rent-a-Ride EC2 instance."
  type        = string
  default     = "vpc-071bd3d0d2b9e1dbe"
}

variable "ec2_instance_id" {
  description = "Existing Rent-a-Ride application EC2 instance."
  type        = string
  default     = "i-0035a98d6114342e2"
}

variable "ec2_ssm_parameter_path" {
  description = "SSM Parameter Store application secrets path."
  type        = string
  default     = "/rent-a-ride/task22/*"
}

# ============================================================
# LOCALS
# ============================================================

locals {
  create_custom_domain = (
    trimspace(var.domain_name) != "" &&
    var.create_route53_zone
  )

  s3_bucket_name = "rent-a-ride-task22-static-332730082659"

  cloudfront_api_origin_id = "rent-a-ride-ec2-origin"
  cloudfront_s3_origin_id  = "rent-a-ride-s3-origin"
}

# ============================================================
# EXISTING RENT-A-RIDE EC2 INSTANCE
#
# Preserve existing Terraform resource address.
# Existing original application must not be replaced.
# ============================================================

resource "aws_instance" "dynamic_website" {
  ami                         = "ami-01545e17d67f713fd"
  instance_type               = "t3.micro"
  subnet_id                   = "subnet-0f079f0e6d7be2223"
  associate_public_ip_address = true

  iam_instance_profile = aws_iam_instance_profile.ec2_ssm_profile.name

  vpc_security_group_ids = [
    aws_security_group.dynamic_website.id
  ]

  tags = {
    Name        = "Rent-a-Ride-Task22-Dynamic-Website"
    Project     = "Rent-a-Ride"
    Task        = "Task22"
    Environment = "Learning"
  }

  lifecycle {
    prevent_destroy = true
    ignore_changes  = all
  }
}

# ============================================================
# S3 BUCKET - ORIGINAL REACT FRONTEND
# Private bucket accessed through CloudFront OAC.
# ============================================================

resource "aws_s3_bucket" "static_website" {
  bucket = local.s3_bucket_name

  lifecycle {
    prevent_destroy = true
  }

  tags = {
    Name        = "Rent-a-Ride Original React Frontend"
    Project     = "Rent-a-Ride"
    Application = "Original Rent-a-Ride"
    Task        = "Task22"
    Environment = "Learning"
  }
}

resource "aws_s3_bucket_public_access_block" "static_website" {
  bucket = aws_s3_bucket.static_website.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "static_website" {
  bucket = aws_s3_bucket.static_website.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# Retained for the existing bucket configuration.
# CloudFront uses the S3 REST endpoint with OAC, not
# the public S3 website endpoint.

resource "aws_s3_bucket_website_configuration" "static_website" {
  bucket = aws_s3_bucket.static_website.id

  index_document {
    suffix = "index.html"
  }

  error_document {
    key = "index.html"
  }
}

# ============================================================
# CLOUDFRONT OAC - PRIVATE REACT FRONTEND
# ============================================================

resource "aws_cloudfront_origin_access_control" "static_website" {
  name                              = "rent-a-ride-task22-s3-oac"
  description                       = "Private S3 access for Rent-a-Ride Original React Frontend"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

# ============================================================
# CLOUDFRONT FUNCTION - REACT SPA ROUTING
#
# React frontend routes return index.html.
# API paths are handled by the separate API behavior.
# ============================================================

resource "aws_cloudfront_function" "spa_router" {
  name    = "rent-a-ride-task22-spa-router"
  runtime = "cloudfront-js-2.0"
  comment = "React SPA routing for Original Rent-a-Ride Application"
  publish = true

  code = <<-JS
    function handler(event) {
      var request = event.request;
      var uri = request.uri;

      if (
        uri !== "/api" &&
        !uri.startsWith("/api/") &&
        !uri.includes(".")
      ) {
        request.uri = "/index.html";
      }

      return request;
    }
  JS
}

# ============================================================
# CLOUDFRONT ORIGIN-FACING PREFIX LIST
# ============================================================

data "aws_ec2_managed_prefix_list" "cloudfront" {
  name = "com.amazonaws.global.cloudfront.origin-facing"
}

# ============================================================
# ROUTE53 HOSTED ZONE
# Only created after a domain is configured.
# ============================================================

resource "aws_route53_zone" "primary" {
  count = local.create_custom_domain ? 1 : 0

  name = var.domain_name

  tags = {
    Project     = "Rent-a-Ride"
    Application = "Original Rent-a-Ride"
    Task        = "Task22"
  }
}

# ============================================================
# ACM CERTIFICATE
# CloudFront ACM certificates must be in us-east-1.
# ============================================================

resource "aws_acm_certificate" "cloudfront" {
  count    = local.create_custom_domain ? 1 : 0
  provider = aws.us_east_1

  domain_name = var.domain_name

  subject_alternative_names = [
    "www.${var.domain_name}"
  ]

  validation_method = "DNS"

  lifecycle {
    create_before_destroy = true
  }

  tags = {
    Project     = "Rent-a-Ride"
    Application = "Original Rent-a-Ride"
    Task        = "Task22"
  }
}

resource "aws_route53_record" "acm_validation" {
  for_each = local.create_custom_domain ? {
    for dvo in aws_acm_certificate.cloudfront[0].domain_validation_options :
    dvo.domain_name => {
      name   = dvo.resource_record_name
      record = dvo.resource_record_value
      type   = dvo.resource_record_type
    }
  } : {}

  zone_id = aws_route53_zone.primary[0].zone_id
  name    = each.value.name
  type    = each.value.type
  ttl     = 60
  records = [each.value.record]

  allow_overwrite = true
}

resource "aws_acm_certificate_validation" "cloudfront" {
  count    = local.create_custom_domain ? 1 : 0
  provider = aws.us_east_1

  certificate_arn = aws_acm_certificate.cloudfront[0].arn

  validation_record_fqdns = [
    for record in aws_route53_record.acm_validation : record.fqdn
  ]
}

# ============================================================
# CLOUDFRONT DISTRIBUTION
#
# Default origin: Original React frontend on private S3.
# API origin: Original Express backend behind Nginx on EC2.
# Database: Existing MongoDB on EC2.
# ============================================================

resource "aws_cloudfront_distribution" "static_website" {
  enabled         = true
  is_ipv6_enabled = true

  comment             = "Rent-a-Ride Original React and Express Application"
  default_root_object = "index.html"
  price_class         = "PriceClass_100"

  aliases = local.create_custom_domain ? [
    var.domain_name,
    "www.${var.domain_name}"
  ] : []

  # ----------------------------------------------------------
  # ORIGINAL REACT FRONTEND - PRIVATE S3
  # ----------------------------------------------------------

  origin {
    domain_name              = aws_s3_bucket.static_website.bucket_regional_domain_name
    origin_id                = local.cloudfront_s3_origin_id
    origin_access_control_id = aws_cloudfront_origin_access_control.static_website.id
  }

  # ----------------------------------------------------------
  # ORIGINAL EXPRESS BACKEND - EXISTING EC2 / NGINX
  # ----------------------------------------------------------

  origin {
    domain_name = aws_instance.dynamic_website.public_dns
    origin_id   = local.cloudfront_api_origin_id

    custom_origin_config {
      http_port              = 80
      https_port             = 443
      origin_protocol_policy = "http-only"
      origin_ssl_protocols   = ["TLSv1.2"]
    }
  }

  # ----------------------------------------------------------
  # DEFAULT BEHAVIOR - REACT FRONTEND
  # ----------------------------------------------------------

  default_cache_behavior {
    target_origin_id       = local.cloudfront_s3_origin_id
    viewer_protocol_policy = "redirect-to-https"

    allowed_methods = [
      "GET",
      "HEAD",
      "OPTIONS"
    ]

    cached_methods = [
      "GET",
      "HEAD"
    ]

    compress        = true
    cache_policy_id = "658327ea-f89d-4fab-a63d-7e88639e58f6"

    function_association {
      event_type   = "viewer-request"
      function_arn = aws_cloudfront_function.spa_router.arn
    }
  }

  # ----------------------------------------------------------
  # API BEHAVIOR - ORIGINAL EXPRESS BACKEND
  #
  # Supports GET, POST, PUT, PATCH and DELETE.
  # Disables API caching.
  # Forwards cookies, query strings and viewer headers
  # except Host, using AllViewerExceptHostHeader.
  # ----------------------------------------------------------

  ordered_cache_behavior {
    path_pattern           = "/api*"
    target_origin_id       = local.cloudfront_api_origin_id
    viewer_protocol_policy = "redirect-to-https"

    allowed_methods = [
      "GET",
      "HEAD",
      "OPTIONS",
      "PUT",
      "POST",
      "PATCH",
      "DELETE"
    ]

    cached_methods = [
      "GET",
      "HEAD"
    ]

    compress = true

    cache_policy_id = "4135ea2d-6df8-44a3-9df3-4b5a84be39ad"

    origin_request_policy_id = "b689b0a8-53d0-40ab-baf2-68738e2966ac"
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    cloudfront_default_certificate = !local.create_custom_domain

    acm_certificate_arn = local.create_custom_domain ? (
      aws_acm_certificate_validation.cloudfront[0].certificate_arn
    ) : null

    ssl_support_method = local.create_custom_domain ? "sni-only" : null

    minimum_protocol_version = local.create_custom_domain ? (
      "TLSv1.2_2021"
    ) : null
  }

  tags = {
    Name        = "Rent-a-Ride Original Application CloudFront"
    Project     = "Rent-a-Ride"
    Application = "Original Rent-a-Ride"
    Task        = "Task22"
    Environment = "Learning"
  }
}

# ============================================================
# S3 BUCKET POLICY
# Only this CloudFront distribution can read frontend objects.
# ============================================================

resource "aws_s3_bucket_policy" "cloudfront_access" {
  bucket = aws_s3_bucket.static_website.id

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid    = "AllowCloudFrontServicePrincipalReadOnly"
        Effect = "Allow"

        Principal = {
          Service = "cloudfront.amazonaws.com"
        }

        Action = [
          "s3:GetObject"
        ]

        Resource = "${aws_s3_bucket.static_website.arn}/*"

        Condition = {
          StringEquals = {
            "AWS:SourceArn" = aws_cloudfront_distribution.static_website.arn
          }
        }
      }
    ]
  })
}

# ============================================================
# EXISTING EC2 SECURITY GROUP
#
# Original Express backend is reached through CloudFront.
# No public SSH and no direct public port 3000.
#
# IMPORTANT:
# Preserve existing AWS SG name and description.
# AWS requires replacement to change its description.
# ============================================================

resource "aws_security_group" "dynamic_website" {
  name        = "rent-a-ride-task22-ec2-sg"
  description = "HTTP access for Task 22 dynamic website"
  vpc_id      = var.vpc_id

  ingress {
    description     = "HTTP from CloudFront origin-facing servers"
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    prefix_list_ids = [data.aws_ec2_managed_prefix_list.cloudfront.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name        = "Rent-a-Ride Original Application Backend SG"
    Project     = "Rent-a-Ride"
    Application = "Original Rent-a-Ride"
    Task        = "Task22"
  }

  lifecycle {
    prevent_destroy = true
  }
}

# ============================================================
# IAM ROLE - EC2 SYSTEM MANAGER
# ============================================================

resource "aws_iam_role" "ec2_ssm_role" {
  name = "rent-a-ride-task22-ec2-ssm-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [{
      Effect = "Allow"

      Principal = {
        Service = "ec2.amazonaws.com"
      }

      Action = "sts:AssumeRole"
    }]
  })

  tags = {
    Project     = "Rent-a-Ride"
    Application = "Original Rent-a-Ride"
    Task        = "Task22"
  }
}

resource "aws_iam_role_policy_attachment" "ec2_ssm_policy" {
  role       = aws_iam_role.ec2_ssm_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# ============================================================
# IAM POLICY - READ ORIGINAL APPLICATION SECRETS FROM SSM
# ============================================================

resource "aws_iam_role_policy" "read_application_secrets" {
  name = "RentARideTask22ReadSecrets"
  role = aws_iam_role.ec2_ssm_role.id

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [{
      Effect = "Allow"

      Action = [
        "ssm:GetParameter",
        "ssm:GetParameters"
      ]

      Resource = "arn:aws:ssm:ap-south-1:332730082659:parameter${trimsuffix(var.ec2_ssm_parameter_path, "*")}*"
    }]
  })
}

# ============================================================
# EC2 INSTANCE PROFILE
# ============================================================

resource "aws_iam_instance_profile" "ec2_ssm_profile" {
  name = "rent-a-ride-task22-ec2-ssm-profile"
  role = aws_iam_role.ec2_ssm_role.name
}

# ============================================================
# ROUTE53 - ROOT DOMAIN A RECORD
# ============================================================

resource "aws_route53_record" "root" {
  count = local.create_custom_domain ? 1 : 0

  zone_id = aws_route53_zone.primary[0].zone_id
  name    = var.domain_name
  type    = "A"

  alias {
    name                   = aws_cloudfront_distribution.static_website.domain_name
    zone_id                = aws_cloudfront_distribution.static_website.hosted_zone_id
    evaluate_target_health = false
  }
}

# ============================================================
# ROUTE53 - WWW A RECORD
# ============================================================

resource "aws_route53_record" "www" {
  count = local.create_custom_domain ? 1 : 0

  zone_id = aws_route53_zone.primary[0].zone_id
  name    = "www.${var.domain_name}"
  type    = "A"

  alias {
    name                   = aws_cloudfront_distribution.static_website.domain_name
    zone_id                = aws_cloudfront_distribution.static_website.hosted_zone_id
    evaluate_target_health = false
  }
}

# ============================================================
# ROUTE53 - ROOT AAAA RECORD
# ============================================================

resource "aws_route53_record" "root_ipv6" {
  count = local.create_custom_domain ? 1 : 0

  zone_id = aws_route53_zone.primary[0].zone_id
  name    = var.domain_name
  type    = "AAAA"

  alias {
    name                   = aws_cloudfront_distribution.static_website.domain_name
    zone_id                = aws_cloudfront_distribution.static_website.hosted_zone_id
    evaluate_target_health = false
  }
}

# ============================================================
# ROUTE53 - WWW AAAA RECORD
# ============================================================

resource "aws_route53_record" "www_ipv6" {
  count = local.create_custom_domain ? 1 : 0

  zone_id = aws_route53_zone.primary[0].zone_id
  name    = "www.${var.domain_name}"
  type    = "AAAA"

  alias {
    name                   = aws_cloudfront_distribution.static_website.domain_name
    zone_id                = aws_cloudfront_distribution.static_website.hosted_zone_id
    evaluate_target_health = false
  }
}

# ============================================================
# OUTPUTS
# ============================================================

output "s3_bucket_name" {
  value = aws_s3_bucket.static_website.id
}

output "cloudfront_distribution_id" {
  value = aws_cloudfront_distribution.static_website.id
}

output "cloudfront_domain_name" {
  value = aws_cloudfront_distribution.static_website.domain_name
}

output "cloudfront_https_url" {
  value = "https://${aws_cloudfront_distribution.static_website.domain_name}"
}

output "ec2_instance_id" {
  value = aws_instance.dynamic_website.id
}

output "ec2_public_ip" {
  value = aws_instance.dynamic_website.public_ip
}

output "ec2_public_dns" {
  value = aws_instance.dynamic_website.public_dns
}

output "custom_domain_url" {
  value = local.create_custom_domain ? (
    "https://${var.domain_name}"
  ) : "Not configured - domain required"
}

output "route53_name_servers" {
  value = local.create_custom_domain ? (
    aws_route53_zone.primary[0].name_servers
  ) : []
}

output "acm_certificate_region" {
  value = local.create_custom_domain ? "us-east-1" : "Not configured"
}
