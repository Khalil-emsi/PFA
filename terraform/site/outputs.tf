output "gateway_public_ip" {
  description = "Address pfSense connects to"
  value       = aws_eip.gateway.public_ip
}

output "app_private_ip" {
  value = aws_instance.app.private_ip
}
