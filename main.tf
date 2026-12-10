# Root module: two EC2 instances (app and nagios) in an existing VPC and subnet, plus a generated
# Ansible inventory (inventory.ini) so the playbooks can configure them straight after apply.
#
# Why the VPC lookup: monitoring traffic (Nagios ping and SSH checks to the app's private IP) only
# needs to come from inside the VPC, so those rules use the VPC CIDR instead of 0.0.0.0/0.
data "aws_vpc" "selected" {
  id = var.vpc_id
}

locals {
  ssh_cidr_blocks = concat(var.admin_cidr_blocks, [data.aws_vpc.selected.cidr_block])
}

module "app" {
  source           = "./modules/ec2"
  instance_name    = "app"
  vpc_id           = var.vpc_id
  subnet_id        = var.subnet_id
  key_name         = var.key_name
  ami              = var.ami
  instance_type    = var.instance_type
  ssh_cidr_blocks  = local.ssh_cidr_blocks
  http_cidr_blocks = var.http_cidr_blocks
  icmp_cidr_blocks = [data.aws_vpc.selected.cidr_block]
}

module "nagios" {
  source           = "./modules/ec2"
  instance_name    = "nagios"
  vpc_id           = var.vpc_id
  subnet_id        = var.subnet_id
  key_name         = var.key_name
  ami              = var.ami
  instance_type    = var.instance_type
  ssh_cidr_blocks  = local.ssh_cidr_blocks
  http_cidr_blocks = var.nagios_ui_cidr_blocks
  icmp_cidr_blocks = [data.aws_vpc.selected.cidr_block]
}

resource "local_file" "ansible_inventory" {
  content = templatefile("${path.module}/inventory.tpl", {
    nagios_public_ip  = module.nagios.public-ip-address
    nagios_private_ip = module.nagios.private-ip-address
    app_public_ip     = module.app.public-ip-address
    app_private_ip    = module.app.private-ip-address
    private_key_path  = var.private_key_path
  })
  filename        = "inventory.ini"
  file_permission = "0600"
}
