provider "aws" {
  region = var.aws_region
}

# ─── Key Pair ────────────────────────────────────────────────────────────────
resource "aws_key_pair" "deployer" {
  key_name   = var.key_name
  public_key = file("${path.module}/id_rsa.pub")
}

# ─── Security Group ──────────────────────────────────────────────────────────
resource "aws_security_group" "sih_sg" {
  name        = "${var.project_name}-sg"
  description = "Allow SSH and HTTP for SIH model services"

  ingress {
    description = "SSH"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "HTTP Nginx"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "Abuse Model"
    from_port   = 8000
    to_port     = 8000
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "Voice Model"
    from_port   = 8001
    to_port     = 8001
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "Vision Model"
    from_port   = 8002
    to_port     = 8002
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name    = "${var.project_name}-sg"
    Project = var.project_name
  }
}

# ─── AMI Data Source (Ubuntu 22.04 LTS) ──────────────────────────────────────
data "aws_ami" "ubuntu" {
  most_recent = true

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

  owners = ["099720109477"] # Canonical
}

# ─── EC2: Abuse Model (t2.small, 8 GB) ──────────────────────────────────────
resource "aws_instance" "abuse_model" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = var.abuse_instance_type
  key_name                    = aws_key_pair.deployer.key_name
  vpc_security_group_ids      = [aws_security_group.sih_sg.id]
  associate_public_ip_address = true

  root_block_device {
    volume_size = var.abuse_volume_size
    volume_type = "gp2"
  }

  tags = {
    Name    = "${var.project_name}-abuse"
    Role    = "abuse"
    Project = var.project_name
  }
}

# ─── EC2: Vision Model (t2.medium, 20 GB) ───────────────────────────────────
resource "aws_instance" "vision_model" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = var.vision_instance_type
  key_name                    = aws_key_pair.deployer.key_name
  vpc_security_group_ids      = [aws_security_group.sih_sg.id]
  associate_public_ip_address = true

  root_block_device {
    volume_size = var.vision_volume_size
    volume_type = "gp2"
  }

  tags = {
    Name    = "${var.project_name}-vision"
    Role    = "vision"
    Project = var.project_name
  }
}

# ─── EC2: Voice Model (t2.large, 50 GB) ─────────────────────────────────────
resource "aws_instance" "voice_model" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = var.voice_instance_type
  key_name                    = aws_key_pair.deployer.key_name
  vpc_security_group_ids      = [aws_security_group.sih_sg.id]
  associate_public_ip_address = true

  root_block_device {
    volume_size = var.voice_volume_size
    volume_type = "gp2"
  }

  tags = {
    Name    = "${var.project_name}-voice"
    Role    = "voice"
    Project = var.project_name
  }
}
