# Instance addresses, used by the root module to render the Ansible inventory.
output "public-ip-address" {
  value = aws_instance.this.public_ip
}

output "private-ip-address" {
  value = aws_instance.this.private_ip
}
