# Jenkins EC2 Instance Module

# Data sources
data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["amzn2-ami-hvm-*-x86_64-gp2"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# Jenkins Security Group
resource "aws_security_group" "jenkins" {
  name_prefix = "${var.cluster_name}-jenkins-"
  vpc_id      = var.vpc_id
  description = "Security group for Jenkins server"

  # SSH access from Bastion Host only
  ingress {
    description     = "SSH from Bastion"
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    security_groups = [var.bastion_security_group_id]
  }

  # HTTP access from Bastion Host only
  ingress {
    description     = "Jenkins Web UI from Bastion"
    from_port       = 8080
    to_port         = 8080
    protocol        = "tcp"
    security_groups = [var.bastion_security_group_id]
  }

  # Jenkins agent communication from VPC
  ingress {
    description = "Jenkins Agent"
    from_port   = 50000
    to_port     = 50000
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
  }

  # All outbound traffic
  egress {
    description = "All outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.tags, {
    Name = "${var.cluster_name}-jenkins-sg"
  })
}

# IAM Role for Jenkins EC2 instance
resource "aws_iam_role" "jenkins" {
  name = "${var.cluster_name}-jenkins-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })

  tags = var.tags
}

# IAM Policy for Jenkins (ECR, EKS, EC2 access)
resource "aws_iam_role_policy" "jenkins" {
  name = "${var.cluster_name}-jenkins-policy"
  role = aws_iam_role.jenkins.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ecr:GetAuthorizationToken",
          "ecr:BatchCheckLayerAvailability",
          "ecr:GetDownloadUrlForLayer",
          "ecr:BatchGetImage",
          "ecr:PutImage",
          "ecr:InitiateLayerUpload",
          "ecr:UploadLayerPart",
          "ecr:CompleteLayerUpload"
        ]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "eks:DescribeCluster",
          "eks:ListClusters"
        ]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "ec2:DescribeInstances",
          "ec2:DescribeImages",
          "ec2:DescribeSnapshots",
          "ec2:DescribeVolumes"
        ]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "sts:GetCallerIdentity"
        ]
        Resource = "*"
      }
    ]
  })
}

# Attach AWS managed policies
resource "aws_iam_role_policy_attachment" "jenkins_ssm" {
  role       = aws_iam_role.jenkins.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# IAM Instance Profile
resource "aws_iam_instance_profile" "jenkins" {
  name = "${var.cluster_name}-jenkins-profile"
  role = aws_iam_role.jenkins.name

  tags = var.tags
}

# Key Pair for SSH access
resource "aws_key_pair" "jenkins" {
  count      = var.create_key_pair ? 1 : 0
  key_name   = "${var.cluster_name}-jenkins-key"
  public_key = var.public_key

  tags = var.tags
}

# User data script for Jenkins installation
locals {
  user_data = base64encode(templatefile("${path.module}/user-data.sh", {
    jenkins_admin_password = var.jenkins_admin_password
    cluster_name          = var.cluster_name
    aws_region           = var.aws_region
  }))
}

# Jenkins EC2 Instance
resource "aws_instance" "jenkins" {
  ami                    = data.aws_ami.amazon_linux.id
  instance_type          = var.instance_type
  key_name              = var.create_key_pair ? aws_key_pair.jenkins[0].key_name : var.existing_key_name
  vpc_security_group_ids = [aws_security_group.jenkins.id]
  subnet_id             = var.private_subnet_id  # Changed to private subnet
  iam_instance_profile  = aws_iam_instance_profile.jenkins.name

  user_data = local.user_data

  root_block_device {
    volume_type           = "gp3"
    volume_size           = var.root_volume_size
    delete_on_termination = true
    encrypted             = true

    tags = merge(var.tags, {
      Name = "${var.cluster_name}-jenkins-root"
    })
  }

  # Additional EBS volume for Jenkins data
  ebs_block_device {
    device_name           = "/dev/xvdf"
    volume_type           = "gp3"
    volume_size           = var.data_volume_size
    delete_on_termination = false
    encrypted             = true

    tags = merge(var.tags, {
      Name = "${var.cluster_name}-jenkins-data"
    })
  }

  tags = merge(var.tags, {
    Name = "${var.cluster_name}-jenkins"
    Type = "Jenkins"
  })

  lifecycle {
    create_before_destroy = true
  }
}

# Elastic IP for Jenkins (optional)
resource "aws_eip" "jenkins" {
  count    = var.create_eip ? 1 : 0
  instance = aws_instance.jenkins.id
  domain   = "vpc"

  tags = merge(var.tags, {
    Name = "${var.cluster_name}-jenkins-eip"
  })

  depends_on = [aws_instance.jenkins]
}
