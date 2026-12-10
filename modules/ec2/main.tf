# One Ubuntu EC2 instance plus its own security group. Used twice by the root module (app, nagios).
#
# Why the security group changed: SSH (22), NRPE (5666) and ICMP used to be open to 0.0.0.0/0.
# - SSH is now limited to the CIDRs the caller passes (the admin's IP plus the VPC, so the Nagios
#   server can run its check_ssh probe).
# - 5666 (NRPE) was removed: no NRPE agent is installed by the Ansible roles, so the rule only exposed
#   an unused port.
# - ICMP is limited to the caller's CIDRs (the VPC), which is where the Nagios PING check comes from.
# HTTP stays public by default because the app (and the Nagios web UI, behind basic auth) serve on 80.
resource "aws_security_group" "this" {
  name        = "${var.instance_name}-sg"
  description = "Access rules for the ${var.instance_name} instance"
  vpc_id      = var.vpc_id

  ingress {
    description = "SSH from admin and in-VPC monitoring"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = var.ssh_cidr_blocks
  }

  ingress {
    description = "HTTP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = var.http_cidr_blocks
  }

  dynamic "ingress" {
    for_each = length(var.icmp_cidr_blocks) > 0 ? [1] : []
    content {
      description = "ICMP for monitoring"
      from_port   = -1
      to_port     = -1
      protocol    = "icmp"
      cidr_blocks = var.icmp_cidr_blocks
    }
  }

  egress {
    description = "All outbound (apt, Docker Hub, git clone)"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_instance" "this" {
  ami                         = var.ami
  subnet_id                   = var.subnet_id
  instance_type               = var.instance_type
  associate_public_ip_address = true
  # vpc_security_group_ids (not security_groups) is the correct argument for a subnet in a VPC;
  # security_groups expects names in the default VPC and forces replacement on every plan.
  vpc_security_group_ids = [aws_security_group.this.id]
  key_name               = var.key_name

  # Require IMDSv2 so a server-side request forgery bug can't read instance credentials via IMDSv1.
  metadata_options {
    http_tokens   = "required"
    http_endpoint = "enabled"
  }

  root_block_device {
    encrypted = true
  }

  tags = {
    Name = var.instance_name
  }
}
