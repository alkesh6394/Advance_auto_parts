data "aws_ssm_parameter" "al2023_x86" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

data "aws_ssm_parameter" "al2023_arm" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-arm64"
}

data "aws_ec2_instance_type" "app" {
  for_each      = var.instances
  instance_type = each.value.instance_type
}

locals {
  ami_ids = {
    for name, cfg in var.instances : name => (
      cfg.ami_id != "" ? cfg.ami_id : (
        contains(data.aws_ec2_instance_type.app[name].supported_architectures, "arm64") && !contains(data.aws_ec2_instance_type.app[name].supported_architectures, "x86_64")
        ? data.aws_ssm_parameter.al2023_arm.insecure_value
        : data.aws_ssm_parameter.al2023_x86.insecure_value
      )
    )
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
}

resource "aws_iam_role_policy_attachment" "session_manager" {
  role       = aws_iam_role.session_manager.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_role_policy" "session_manager" {
  count = var.enable_session_logging || var.kms_key_arn != "" || length(var.bucket_arns) > 0 ? 1 : 0

  name = "${var.environment}-ec2-session"
  role = aws_iam_role.session_manager.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = concat(
      var.enable_session_logging ? [
        {
          Effect   = "Allow"
          Action   = ["logs:CreateLogStream", "logs:PutLogEvents", "logs:DescribeLogStreams"]
          Resource = "${aws_cloudwatch_log_group.session_manager[0].arn}:*"
        },
        {
          Effect   = "Allow"
          Action   = ["logs:DescribeLogGroups"]
          Resource = "*"
        }
      ] : [],
      var.kms_key_arn != "" ? [
        {
          Effect   = "Allow"
          Action   = ["kms:Decrypt", "kms:GenerateDataKey", "kms:DescribeKey"]
          Resource = var.kms_key_arn
        }
      ] : [],
      length(var.bucket_arns) > 0 ? [
        {
          Effect   = "Allow"
          Action   = ["s3:ListBucket"]
          Resource = var.bucket_arns
        },
        {
          Effect   = "Allow"
          Action   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
          Resource = [for arn in var.bucket_arns : "${arn}/*"]
        }
      ] : []
    )
  })
}

resource "aws_iam_instance_profile" "session_manager" {
  name_prefix = "${var.environment}-ec2-ssm-"
  role        = aws_iam_role.session_manager.name
}

resource "aws_security_group" "app_server" {
  name_prefix = "${var.environment}-ec2-"
  description = "Private EC2. No inbound. Outbound HTTPS and PostgreSQL only."
  vpc_id      = var.vpc_id

  egress {
    description = "HTTPS for Session Manager, SSM endpoints, and AWS APIs"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "PostgreSQL to Aurora inside the VPC"
    from_port   = 5432
    to_port     = 5432
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
  }

  tags = { Name = "${var.environment}-ec2-sg" }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_cloudwatch_log_group" "session_manager" {
  #checkov:skip=CKV_AWS_338:Retention is chosen per environment, not forced to one year

  count = var.enable_session_logging ? 1 : 0

  name              = "/aws/ssm/${var.environment}"
  retention_in_days = var.log_retention_days
  kms_key_id        = var.kms_key_arn != "" ? var.kms_key_arn : null
}

resource "aws_ssm_document" "session_manager" {
  count = var.enable_session_logging ? 1 : 0

  name            = "SSM-SessionManagerRunShell"
  document_type   = "Session"
  document_format = "JSON"

  content = jsonencode({
    schemaVersion = "1.0"
    description   = "Send Session Manager output to CloudWatch."
    sessionType   = "Standard_Stream"
    inputs = {
      cloudWatchLogGroupName      = aws_cloudwatch_log_group.session_manager[0].name
      cloudWatchEncryptionEnabled = var.kms_key_arn != ""
      cloudWatchStreamingEnabled  = true
      kmsKeyId                    = var.kms_key_arn != "" ? var.kms_key_arn : ""
      runAsEnabled                = false
    }
  })
}

resource "aws_instance" "app_server" {
  #checkov:skip=CKV_AWS_135:Graviton and t-family instances used here are EBS optimized by default

  for_each = var.autoscaling.enabled ? {} : var.instances

  ami                         = local.ami_ids[each.key]
  instance_type               = each.value.instance_type
  subnet_id                   = each.value.subnet_id
  vpc_security_group_ids      = [aws_security_group.app_server.id]
  iam_instance_profile        = aws_iam_instance_profile.session_manager.name
  associate_public_ip_address = false
  monitoring                  = var.detailed_monitoring

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  root_block_device {
    volume_size           = each.value.volume_size
    volume_type           = "gp3"
    encrypted             = true
    kms_key_id            = var.kms_key_arn != "" ? var.kms_key_arn : null
    delete_on_termination = true
  }

  tags = { Name = "${var.environment}-ec2-${each.value.name}" }

  depends_on = [aws_iam_role_policy_attachment.session_manager]

  lifecycle {
    ignore_changes = [ami]
  }
}

resource "aws_launch_template" "app" {
  for_each = var.autoscaling.enabled ? var.instances : {}

  name_prefix   = "${var.environment}-${each.key}-"
  image_id      = local.ami_ids[each.key]
  instance_type = each.value.instance_type

  vpc_security_group_ids = [aws_security_group.app_server.id]

  iam_instance_profile {
    name = aws_iam_instance_profile.session_manager.name
  }

  monitoring {
    enabled = var.detailed_monitoring
  }

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  block_device_mappings {
    device_name = "/dev/xvda"
    ebs {
      volume_size           = each.value.volume_size
      volume_type           = "gp3"
      encrypted             = true
      kms_key_id            = var.kms_key_arn != "" ? var.kms_key_arn : null
      delete_on_termination = true
    }
  }

  tag_specifications {
    resource_type = "instance"
    tags          = { Name = "${var.environment}-ec2-${each.value.name}" }
  }

  lifecycle {
    ignore_changes = [image_id]
  }
}

resource "aws_autoscaling_group" "app" {
  for_each = var.autoscaling.enabled ? var.instances : {}

  name_prefix         = "${var.environment}-${each.key}-"
  min_size            = var.autoscaling.min_size
  max_size            = var.autoscaling.max_size
  desired_capacity    = var.autoscaling.desired_capacity
  vpc_zone_identifier = var.private_subnet_ids
  health_check_type   = "EC2"

  launch_template {
    id      = aws_launch_template.app[each.key].id
    version = "$Latest"
  }

  instance_refresh {
    strategy = "Rolling"
    preferences {
      min_healthy_percentage = 50
    }
  }

  tag {
    key                 = "Name"
    value               = "${var.environment}-ec2-${each.value.name}"
    propagate_at_launch = true
  }

  depends_on = [aws_iam_role_policy_attachment.session_manager]
}

resource "aws_autoscaling_policy" "cpu" {
  for_each = var.autoscaling.enabled ? var.instances : {}

  name                   = "${var.environment}-${each.key}-cpu"
  autoscaling_group_name = aws_autoscaling_group.app[each.key].name
  policy_type            = "TargetTrackingScaling"

  target_tracking_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ASGAverageCPUUtilization"
    }
    target_value = 60
  }
}
