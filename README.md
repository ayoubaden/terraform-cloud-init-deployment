# Automating an EC2 Deployment with Terraform and Cloud-Init

## Overview

This project uses Terraform to deploy an EC2 instance on AWS that configures itself on first boot using cloud-init. When the instance starts, cloud-init installs NGINX, enables it and starts it, so the web server is reachable straight away with no manual steps.

This is the second Terraform assignment from the CoderCo DevOps bootcamp. I wrote the configuration from scratch to make sure I understood every block rather than copying it.

### Key Achievements

- Provisioned an EC2 instance and security group entirely with Terraform
- Wrote a cloud-init configuration that installs and starts NGINX on boot
- Passed the cloud-init file to the instance through Terraform's `user_data`
- Used variables for the AMI and instance type, and outputs for the public IP and URL
- Verified the deployment in the browser and in the AWS console, then destroyed it cleanly

## Technologies Used

| Technology | Purpose |
|------------|---------|
| Terraform | Infrastructure as Code: defines and provisions the AWS resources |
| AWS EC2 | Virtual server that runs NGINX |
| AWS Security Groups | Firewall rules for the instance |
| Cloud-init | Configures the instance automatically on first boot |
| NGINX | Web server |
| Ubuntu | Operating system on the instance |

## Architecture

```
            Internet
               │
               ▼  HTTP (port 80)
   ┌────────────────────────────────┐
   │ Security group: nginx-sg       │
   │  in:  TCP 80 from 0.0.0.0/0    │
   │  out: all traffic              │
   └───────────────┬────────────────┘
                   ▼
   ┌────────────────────────────────┐
   │ EC2: nginx-server              │
   │ t3.micro, eu-west-2            │
   │ public IP                      │
   │ cloud-init → NGINX             │
   └────────────────────────────────┘
```

### How It Works

1. Terraform creates the security group first, because the instance references its ID.
2. Terraform creates the EC2 instance, attaches the security group, gives it a public IP and passes `cloud-init.yaml` as user data.
3. On first boot, cloud-init reads the user data, refreshes the package list, installs NGINX and runs `systemctl enable --now nginx`.
4. Terraform prints the public IP and the website URL as outputs.
5. Visiting the URL shows the NGINX welcome page.

## Project Structure

```
terraform-cloud-init/
├── main.tf            # Provider, security group and EC2 instance
├── variables.tf       # Input variables (AMI, instance type)
├── outputs.tf         # Public IP and website URL
├── cloud-init.yaml    # Cloud-init configuration run on first boot
├── Screenshots/       # Proof of the working deployment
└── README.md
```

## Terraform Configuration

### main.tf

Defines the AWS provider, the security group and the EC2 instance.

```hcl
terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = "eu-west-2"
}

resource "aws_security_group" "nginx_sg" {
  name        = "nginx-sg"
  description = "Allow HTTP in and all traffic out"

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_instance" "web_server" {
  ami                         = var.ami
  instance_type               = var.instance_type
  vpc_security_group_ids      = [aws_security_group.nginx_sg.id]
  user_data                   = file("${path.module}/cloud-init.yaml")
  associate_public_ip_address = true

  tags = {
    Name = "nginx-server"
  }
}
```

- **Provider:** AWS, pinned to version 6.x (`~> 6.0`), in the London region.
- **Security group:** allows HTTP (port 80) in from anywhere so the site is public, and all traffic out so the instance can download NGINX. `protocol = "-1"` with ports `0`–`0` means all traffic.
- **EC2 instance:** reads the AMI and instance type from variables, attaches the security group by referencing `aws_security_group.nginx_sg.id`, reads the cloud-init file with `file()`, and has a `Name` tag so it is easy to find in the console.

### variables.tf

| Variable | Type | Default | Description |
|----------|------|---------|-------------|
| `ami` | string | `ami-0bce970415466784a` | AMI ID for eu-west-2 (London) |
| `instance_type` | string | `t3.micro` | EC2 instance size |

### outputs.tf

| Output | Value | Description |
|--------|-------|-------------|
| `public_ip` | `aws_instance.web_server.public_ip` | Public IP of the instance |
| `website_url` | `"http://${aws_instance.web_server.public_ip}"` | Full URL to open in the browser |

## Automated Configuration with Cloud-Init

```yaml
#cloud-config
package_update: true

packages:
  - nginx

runcmd:
  - systemctl enable --now nginx
```

### Configuration Process

1. `#cloud-config` tells cloud-init that this is a cloud-config file and not a shell script. It must be the very first line.
2. `package_update: true` refreshes the package list (the same as `apt update`).
3. `packages` installs NGINX.
4. `runcmd` runs `systemctl enable --now nginx`, which starts NGINX now and also on every reboot.

### Why Use Cloud-Init?

- The instance comes online fully configured with no manual SSH steps.
- The configuration is declarative YAML, which is easier to read than a long bash script.
- It lives in the repo next to the Terraform code, so the whole setup is version-controlled and repeatable.
- It only runs on the first boot, so it sets the server up once and then stays out of the way.

In my first Terraform assignment I used a bash script as user data. This time I used cloud-config YAML, which shows the two ways user data can be written.

## Deployment Instructions

### Prerequisites

- An AWS account with an IAM user (not root)
- AWS CLI configured (`aws sts get-caller-identity` should return your account)
- Terraform installed

### 1. Clone the Repository

```bash
git clone https://github.com/ayoubaden/terraform-cloud-init-deployment.git
cd terraform-cloud-init-deployment
```

### 2. Initialise Terraform

```bash
terraform init
```

Downloads the AWS provider from the Terraform Registry.

### 3. Format the Configuration

```bash
terraform fmt
```

### 4. Validate the Configuration

```bash
terraform validate
```

### 5. Preview the Infrastructure

```bash
terraform plan
```

Expected result: `Plan: 2 to add, 0 to change, 0 to destroy.`

### 6. Deploy the Infrastructure

```bash
terraform apply
```

Type `yes` to confirm. Terraform prints the outputs when it finishes.

### 7. Access NGINX

Wait 1–2 minutes for cloud-init to finish, then open the `website_url` output in a browser.

### 8. Destroy the Infrastructure

```bash
terraform destroy
```

## Deployment Verification

| Check | Result |
|-------|--------|
| `terraform validate` | Success: the configuration is valid |
| `terraform apply` | 2 resources added (security group and instance) |
| Security group created before the instance | Yes, because of the `.id` reference |
| Outputs | `public_ip` and `website_url` printed |
| EC2 console | Instance `nginx-server` running, 3/3 status checks passed |
| Browser | "Welcome to nginx!" page loaded |

## Screenshots

### 1. Terraform Plan

![Terraform plan](Screenshots/terraform-plan.png)

### 2. Terraform Apply

![Terraform apply](Screenshots/terraform-apply.jpg)

### 3. AWS EC2 Instance

![EC2 instance](Screenshots/ec2-instance.png)

### 4. NGINX Welcome Page

![NGINX welcome page](Screenshots/nginx-welcome.png)

### 5. Terraform Destroy

![Terraform destroy](Screenshots/terraform-destroy.png)

## Troubleshooting and Lessons Learned

### File Not Found in `user_data`

`terraform validate` failed with `no file exists at "./<cloud-init.yaml>"`. I had left the angle brackets from a placeholder in the path, and before that I had used the folder name instead of the file name.

**Lesson:** `path.module` already points to the folder containing `main.tf`, so only the file name goes after it. Reading the error carefully (file, line and the path it looked for) showed exactly what was wrong.

### Referencing the Security Group

I first wrote `vpc_security_group_ids = nginx_sg`, then `[aws_security_group.nginx_sg]`. Terraform needs the full reference in the form type.label.attribute, inside a list.

**Lesson:** the correct value is `[aws_security_group.nginx_sg.id]`. The same pattern is used in the outputs: `aws_instance.web_server.public_ip`.

### Invalid Resource Label

I named the security group `nginx.sg`. Dots are not allowed in labels because Terraform uses dots to separate the parts of a reference.

**Lesson:** use underscores or hyphens in labels, for example `nginx_sg`.

### Cloud-Init Format

My first attempt at the YAML started with `#!/bin/bash` and did not use list syntax. Cloud-init would not have treated it as a cloud-config file.

**Lesson:** a cloud-config file must start with `#cloud-config`, and `packages` and `runcmd` are YAML lists, so each item needs a `-`.

### `start` vs `enable`

Using only `systemctl start nginx` would start NGINX now but not after a reboot.

**Lesson:** `systemctl enable --now nginx` does both.

## Security Considerations

- Only port 80 is open inbound. No SSH port is open.
- The site uses plain HTTP, which is fine for a lab but not for real traffic.
- The Terraform state file is excluded from Git because it contains resource details.

### Production Improvements

- Add HTTPS with an Application Load Balancer and an ACM certificate
- Look up the AMI with a data source instead of hard-coding the ID
- Use a custom VPC instead of the default one
- Store Terraform state remotely in S3 with locking
- Use AWS Systems Manager Session Manager for access instead of SSH
- Serve a custom page with cloud-init's `write_files` module

## What I Learned

- How Terraform builds resources in the right order by following references between them
- How to reference attributes using type.label.attribute
- How outputs read values from the state after `apply`, and how `${}` inserts a value into a string
- How cloud-init uses the user data on first boot, and the difference between a cloud-config file and a bash script
- How to read Terraform error messages to find the file, line and cause of a problem
- That `plan` compares my code against the state and shows what will change before anything is created

## Conclusion

This project showed how Terraform and cloud-init work together: Terraform builds the infrastructure, and cloud-init configures the server as it boots. The result is a web server that comes online fully configured with no manual steps, and can be rebuilt or destroyed with a single command. Writing it from scratch helped me understand each part properly before moving on to the ECS project.
