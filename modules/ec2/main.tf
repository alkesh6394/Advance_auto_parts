data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-kernel-*-x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

data "aws_iam_policy_document" "session_manager_assume" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "session_manager" {
  name_prefix        = "${var.environment}-ec2-ssm-"
  assume_role_policy = data.aws_iam_policy_document.session_manager_assume.json
  tags               = merge(var.tags, { Name = "${var.environment}-ec2-ssm" })
}

resource "aws_iam_role_policy_attachment" "session_manager" {
  role       = aws_iam_role.session_manager.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "session_manager" {
  name_prefix = "${var.environment}-ec2-ssm-"
  role        = aws_iam_role.session_manager.name
  tags        = merge(var.tags, { Name = "${var.environment}-ec2-ssm" })
}

resource "aws_security_group" "app_server" {
  name_prefix = "${var.environment}-ec2-"
  description = "Private EC2. No inbound. Session Manager uses outbound HTTPS."
  vpc_id      = var.vpc_id

  egress {
    description = "Outbound, including Systems Manager via NAT"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.tags, { Name = "${var.environment}-ec2-sg" })

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_instance" "app_server" {
  ami                         = var.ami_id != "" ? var.ami_id : data.aws_ami.amazon_linux.id
  instance_type               = var.instance_type
  subnet_id                   = var.subnet_id
  vpc_security_group_ids      = [aws_security_group.app_server.id]
  iam_instance_profile        = aws_iam_instance_profile.session_manager.name
  associate_public_ip_address = false
  monitoring                  = true

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  root_block_device {
    volume_size           = var.volume_size
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
  }

  tags = merge(var.tags, { Name = "${var.environment}-ec2" })

  depends_on = [aws_iam_role_policy_attachment.session_manager]
}
