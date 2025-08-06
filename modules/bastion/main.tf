# Bastion Host Module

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

# Bastion Host Security Group
resource "aws_security_group" "bastion" {
  name_prefix = "${var.cluster_name}-bastion-"
  vpc_id      = var.vpc_id
  description = "Security group for Bastion Host"

  # SSH access from internet
  ingress {
    description = "SSH from Internet"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = var.allowed_cidr_blocks
  }

  # HTTP access for Jenkins proxy (optional)
  ingress {
    description = "HTTP for Jenkins Proxy"
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = var.allowed_cidr_blocks
  }

  # HTTPS access for Jenkins proxy (optional)
  ingress {
    description = "HTTPS for Jenkins Proxy"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = var.allowed_cidr_blocks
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
    Name = "${var.cluster_name}-bastion-sg"
  })
}

# IAM Role for Bastion Host
resource "aws_iam_role" "bastion" {
  name = "${var.cluster_name}-bastion-role"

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

# IAM Policy for Bastion Host (minimal permissions)
resource "aws_iam_role_policy" "bastion" {
  name = "${var.cluster_name}-bastion-policy"
  role = aws_iam_role.bastion.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ec2:DescribeInstances",
          "ec2:DescribeImages",
          "ec2:DescribeSnapshots",
          "ec2:DescribeVolumes"
        ]
        Resource = "*"
      }
    ]
  })
}

# Attach AWS managed policies
resource "aws_iam_role_policy_attachment" "bastion_ssm" {
  role       = aws_iam_role.bastion.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# IAM Instance Profile
resource "aws_iam_instance_profile" "bastion" {
  name = "${var.cluster_name}-bastion-profile"
  role = aws_iam_role.bastion.name

  tags = var.tags
}

# Key Pair for SSH access
resource "aws_key_pair" "bastion" {
  count      = var.create_key_pair ? 1 : 0
  key_name   = "${var.cluster_name}-bastion-key"
  public_key = var.public_key

  tags = var.tags
}

# User data script for Bastion Host setup
locals {
  user_data = base64encode(templatefile("${path.module}/user-data.sh", {
    cluster_name = var.cluster_name
    aws_region   = var.aws_region
  }))
}

# Bastion Host EC2 Instance
resource "aws_instance" "bastion" {
  ami                    = data.aws_ami.amazon_linux.id
  instance_type          = var.instance_type
  key_name              = var.create_key_pair ? aws_key_pair.bastion[0].key_name : var.existing_key_name
  vpc_security_group_ids = [aws_security_group.bastion.id]
  subnet_id             = var.public_subnet_id
  iam_instance_profile  = aws_iam_instance_profile.bastion.name

  user_data = local.user_data

  root_block_device {
    volume_type           = "gp3"
    volume_size           = var.root_volume_size
    delete_on_termination = true
    encrypted             = true

    tags = merge(var.tags, {
      Name = "${var.cluster_name}-bastion-root"
    })
  }

  tags = merge(var.tags, {
    Name = "${var.cluster_name}-bastion"
    Type = "BastionHost"
  })

  lifecycle {
    create_before_destroy = true
  }
}

# Elastic IP for Bastion Host
resource "aws_eip" "bastion" {
  count    = var.create_eip ? 1 : 0
  instance = aws_instance.bastion.id
  domain   = "vpc"

  tags = merge(var.tags, {
    Name = "${var.cluster_name}-bastion-eip"
  })

  depends_on = [aws_instance.bastion]
}

# Application Load Balancer for Jenkins Proxy (optional)
resource "aws_lb" "jenkins_proxy" {
  count              = var.create_jenkins_alb ? 1 : 0
  name               = "${var.cluster_name}-jenkins-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.bastion.id]
  subnets           = var.public_subnet_ids

  enable_deletion_protection = false

  tags = merge(var.tags, {
    Name = "${var.cluster_name}-jenkins-alb"
  })
}

# ALB Target Group for Jenkins
resource "aws_lb_target_group" "jenkins" {
  count    = var.create_jenkins_alb ? 1 : 0
  name     = "${var.cluster_name}-jenkins-tg"
  port     = 8080
  protocol = "HTTP"
  vpc_id   = var.vpc_id

  health_check {
    enabled             = true
    healthy_threshold   = 2
    interval            = 30
    matcher             = "200,403"  # Jenkins returns 403 for unauthenticated requests
    path                = "/login"
    port                = "traffic-port"
    protocol            = "HTTP"
    timeout             = 5
    unhealthy_threshold = 2
  }

  tags = merge(var.tags, {
    Name = "${var.cluster_name}-jenkins-tg"
  })
}

# ALB Target Group Attachment
resource "aws_lb_target_group_attachment" "jenkins" {
  count            = var.create_jenkins_alb ? 1 : 0
  target_group_arn = aws_lb_target_group.jenkins[0].arn
  target_id        = aws_instance.bastion.id
  port             = 8080
}

# ALB Listener
resource "aws_lb_listener" "jenkins" {
  count             = var.create_jenkins_alb ? 1 : 0
  load_balancer_arn = aws_lb.jenkins_proxy[0].arn
  port              = "80"
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.jenkins[0].arn
  }

  tags = merge(var.tags, {
    Name = "${var.cluster_name}-jenkins-listener"
  })
}
