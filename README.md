<!--
  README for the Terraform + Ansible learning project. It describes only what this repository contains;
  the Security section records the 2026-12 fixes.
-->
# Terraform + Ansible: app server with Nagios monitoring on AWS

Infrastructure-as-code practice project. **Terraform** creates two Ubuntu EC2 instances in an existing
VPC (an app server and a monitoring server) and writes an Ansible inventory; **Ansible** then configures
them: firewall and Docker on the app server, which clones an app repository and runs it in a container
on port 80, and Nagios Core built from source on the monitoring server, which checks the app server.

> **Status:** learning project, not production-ready. It creates billable AWS resources; destroy them when done.

## The problem

Provisioning servers by hand is slow and hard to repeat. This project practises the usual split:
Terraform for the cloud resources, Ansible for what runs on them, with Terraform generating the inventory
so the two stay in step.

## Architecture

```mermaid
flowchart LR
  TF[terraform apply] --> SG1[app-sg] & SG2[nagios-sg]
  TF --> App[EC2: app]
  TF --> Nag[EC2: nagios]
  TF --> Inv[inventory.ini]
  Inv --> Ans[ansible-playbook site.yml]
  Ans -->|ufw, Docker, run container :80| App
  Ans -->|Nagios Core 4.4.6 + plugins, Apache| Nag
  Nag -->|ping, SSH, HTTP checks over private IP| App
```

## Stack

Terraform ≥ 1.12 with the AWS provider ~> 6.18; Ansible with the `community.general` and
`community.docker` collections; Ubuntu 24.04 on t2.micro; Docker CE; Nagios Core 4.4.6, nagios-plugins
2.3.3 and Apache.

## Directory structure

```text
provider.tf, variables.tf, main.tf, outputs.tf   Root module
modules/ec2/                                     One instance + its security group
inventory.tpl                                    Template for the generated inventory.ini
terraform.tfvars.example                         Inputs to copy into terraform.tfvars
site.yml, app.yml, nagios.yml                    Playbooks (site.yml runs both)
roles/ufw, roles/docker, roles/nagios            Ansible roles
group_vars/all.yml                               Shared variables (password from the environment)
requirements.yml                                 Ansible collections
```

## Prerequisites

- Terraform 1.12+, Ansible (ansible-core), and an AWS account with credentials in the standard chain
  (`aws configure`, `AWS_PROFILE` or SSO). No credentials are stored in this repository.
- An existing VPC with a public subnet, and an EC2 key pair whose private key is on your machine.
- The default AMI is Ubuntu 24.04 in `ap-south-1`. Using another region? Set `aws_region` and `ami` together.

## Usage

```bash
git clone https://github.com/swethshaw/terraform.git && cd terraform
cp terraform.tfvars.example terraform.tfvars   # VPC, subnet, key pair, and admin_cidr_blocks = your IP/32
terraform init
terraform plan
terraform apply

ansible-galaxy collection install -r requirements.yml
export NAGIOS_ADMIN_PASSWORD='choose-a-strong-password'   # 12+ characters, used for the Nagios web UI
ansible-playbook -i inventory.ini site.yml

terraform destroy   # when finished
```

After apply, `terraform output` prints both public IPs. The app is at `http://<app_server_public_ip>/`;
Nagios at `http://<nagios_server_public_ip>/nagios` (user `nagiosadmin`).

### Inputs

| Variable | Required | Description |
| --- | --- | --- |
| `vpc_id`, `subnet_id` | yes | Where the instances go |
| `key_name`, `private_key_path` | yes | EC2 key pair and the local path to its private key |
| `admin_cidr_blocks` | yes | Who may SSH in; `0.0.0.0/0` is rejected by validation |
| `nagios_ui_cidr_blocks` | no | Who may open the Nagios UI (default: anyone; restrict it) |
| `http_cidr_blocks` | no | Who may open the app (default: anyone) |
| `aws_region`, `ami`, `instance_type` | no | Defaults: `ap-south-1`, Ubuntu 24.04 AMI, `t2.micro` |

## Validation

There are no automated tests. The `validate` workflow runs `terraform fmt -check`, `terraform validate`
(no backend, no AWS credentials) and `ansible-playbook --syntax-check`; Gitleaks scans every push.

## Security

Fixed in 2026-12:

- SSH (22), NRPE (5666) and ICMP were open to `0.0.0.0/0`. SSH is now limited to `admin_cidr_blocks` plus
  the VPC (for the Nagios SSH check); ICMP to the VPC; 5666 was removed because no NRPE agent is installed.
- The Nagios admin password was a fixed value in the repository. It now comes from `NAGIOS_ADMIN_PASSWORD`, is
  passed to `htpasswd` on stdin and is hidden from Ansible output. Set a new one on any server built before this.
- Instances require IMDSv2 and have encrypted root volumes; `inventory.ini` is written with mode 0600 and git-ignored.
- `vpc_security_group_ids` replaces `security_groups` (the wrong argument for a VPC subnet).
- Playbooks referenced modules from the wrong collections (`community.general.docker_*`,
  `ansible.builtin.ufw`) and failed on current Ansible; they now use `community.docker` and `community.general`.

### Updating servers built before 2026-12

**Read `terraform plan` before applying.** Encrypting the root disk and changing the security group make AWS
replace existing servers, which deletes their data. Set `admin_cidr_blocks` first; it is now required.

## Known limitations

- Most Nagios service checks use the `check_local_*` commands, which measure the **Nagios server itself**,
  not the app server; only the ping, SSH and HTTP checks reach the app. Real remote checks need NRPE or SSH-based checks.
- The Nagios UI is served over plain HTTP with basic auth. Restrict `nagios_ui_cidr_blocks` or add TLS.
- `ansible.cfg` disables SSH host-key checking because the hosts are new on every apply.
- Local Terraform state; `.terraform.lock.hcl` is git-ignored, so provider versions aren't locked.
- The app play deploys a third-party sample repository (`app_repo_url` in app.yml); change it to your own.
- `apt_key` and `apt_repository` are deprecated in ansible-core 2.25 (use `deb822_repository`).

## License

No license file: all rights reserved by the author. Open an issue to ask about reuse.
