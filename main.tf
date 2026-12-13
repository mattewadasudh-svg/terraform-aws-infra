terraform {
  backend "s3" {
    bucket         = "todo-tfstate-mattewadasudh-svg"
    key            = "dev/terraform.tfstate"
    region         = "ap-southeast-2"
    dynamodb_table = "todo-terraform-locks"
  }
}

provider "aws" {
  region = "ap-southeast-2"
}

data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]
  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }
}

module "vpc" {
  source        = "./modules/vpc"
  name          = var.project_name
  vpc_cidr      = var.vpc_cidr
  public_cidrs  = var.public_cidrs
  private_cidrs = var.private_cidrs
  azs           = var.azs
}

resource "aws_security_group" "web_sg" {
  name   = "${var.project_name}-sg"
  vpc_id = module.vpc.vpc_id

  ingress {
    from_port   = 3000
    to_port     = 3000
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.my_ip]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_instance" "app" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = "t3.micro"
  subnet_id              = module.vpc.public_subnet_ids[0]
  vpc_security_group_ids = [aws_security_group.web_sg.id]

  user_data = <<-EOF
    #!/bin/bash
    apt-get update -y && apt-get install -y docker.io
    systemctl enable --now docker
    docker network create todo-net
    docker run -d --name todo-db --network todo-net -e POSTGRES_USER=todouser -e POSTGRES_PASSWORD=supersecretpassword -e POSTGRES_DB=tododb postgres:16-alpine
    sleep 8
    docker run -d --name todo-app --network todo-net -p 3000:3000 -e DB_HOST=todo-db -e DB_PORT=5432 -e POSTGRES_USER=todouser -e POSTGRES_PASSWORD=supersecretpassword -e POSTGRES_DB=tododb ghcr.io/mattewadasudh-svg/todo-devops-project:latest
  EOF

  tags = { Name = "${var.project_name}-server" }
}

output "vpc_id" { value = module.vpc.vpc_id }
output "instance_public_ip" { value = aws_instance.app.public_ip }
