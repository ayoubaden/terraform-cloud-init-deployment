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
  tags                        = { Name = "nginx-server" }
}