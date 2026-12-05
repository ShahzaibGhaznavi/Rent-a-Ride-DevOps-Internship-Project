output "bastion_public_ip" {
  value = aws_instance.bastion.public_ip
}

output "private_instance_ip" {
  value = aws_instance.private.private_ip
}

output "bastion_security_group_id" {
  value = aws_security_group.bastion.id
}

output "private_security_group_id" {
  value = aws_security_group.private.id
}

output "alb_dns_name" {
  description = "Public DNS name of the Application Load Balancer"
  value       = aws_lb.app.dns_name
}
