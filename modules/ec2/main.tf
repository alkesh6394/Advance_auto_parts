data "aws_ssm_parameter" "al2023_x86" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

data "aws_ssm_parameter" "al2023_arm" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-arm64"
}

data "aws_ec2_instance_type" "selected" {
  for_each      = var.instances
  instance_type = each.value.instance_type
}

locals {
  # t4g and the other Graviton types only list arm64. Everything else stays x86.
  ami_id = {
    for name, cfg in var.instances : name => (
      cfg.ami_id != "" ? cfg.ami_id : (
        contains(data.aws_ec2_instance_type.selected[name].supported_architectures, "arm64") &&
        !contains(data.aws_ec2_instance_type.selected[name].supported_architectures, "x86_64")
        ? data.aws_ssm_parameter.al2023_arm.insecure_value
        : data.aws_ssm_parameter.al2023_x86.insecure_value
      )
    )
  }
}

resource "aws_iam_role" "session_manager" {
  name_prefix = "${var.environment}-ec2-ssm-"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRole"
      Principal = { Service = "ec2.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy_attachment" "session_manager" {
  role       = aws_iam_role.session_manager.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "session_manager" {
  name_prefix = "${var.environment}-ec2-ssm-"
  role        = aws_iam_role.session_manager.name
}

resource "aws_iam_role_policy" "session_logs" {
  count = var.enable_session_logging ? 1 : 0

  name = "${var.environment}-ec2-session-logs"
  role = aws_iam_role.session_manager.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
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
    ]
  })
}

resource "aws_iam_role_policy" "kms" {
  count = var.kms_key_arn != "" ? 1 : 0

  name = "${var.environment}-ec2-kms"
  role = aws_iam_role.session_manager.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["kms:Decrypt", "kms:GenerateDataKey", "kms:DescribeKey"]
      Resource = var.kms_key_arn
    }]
  })
}

resource "aws_iam_role_policy" "s3" {
  count = length(var.bucket_arns) > 0 ? 1 : 0

  name = "${var.environment}-ec2-s3"
  role = aws_iam_role.session_manager.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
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
    ]
  })
}

resource "aws_security_group" "app" {
  name_prefix = "${var.environment}-ec2-"
  description = "Private instances. No inbound. HTTPS out, Postgres to the VPC."
  vpc_id      = var.vpc_id

  egress {
    description = "HTTPS for Session Manager and AWS APIs"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "Postgres inside the VPC"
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
  #checkov:skip=CKV_AWS_338:Retention is set per environment
  count = var.enable_session_logging ? 1 : 0

  name              = "/aws/ssm/${var.environment}"
  retention_in_days = var.log_retention_days
  kms_key_id        = var.kms_key_arn != "" ? var.kms_key_arn : null
}

# AWS only uses this exact name as the Session Manager preferences document.
resource "aws_ssm_document" "session_manager" {
  count = var.enable_session_logging ? 1 : 0

  name            = "SSM-SessionManagerRunShell"
  document_type   = "Session"
  document_format = "JSON"

  content = jsonencode({
    schemaVersion = "1.0"
    description   = "Send session output to CloudWatch."
    sessionType   = "Standard_Stream"
    inputs = {
      cloudWatchLogGroupName      = aws_cloudwatch_log_group.session_manager[0].name
      cloudWatchEncryptionEnabled = var.kms_key_arn != ""
      cloudWatchStreamingEnabled  = true
      kmsKeyId                    = var.kms_key_arn
      runAsEnabled                = false
    }
  })
}

resource "aws_instance" "app" {
  #checkov:skip=CKV_AWS_135:These instance types are already EBS optimized
  for_each = var.instances

  ami                         = local.ami_id[each.key]
  instance_type               = each.value.instance_type
  subnet_id                   = each.value.subnet_id
  vpc_security_group_ids      = [aws_security_group.app.id]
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

  tags = { Name = "${var.environment}-ec2-${each.key}" }

  depends_on = [
    aws_iam_role_policy_attachment.session_manager,
    aws_iam_role_policy.session_logs,
    aws_iam_role_policy.kms,
    aws_iam_role_policy.s3,
  ]

  lifecycle {
    ignore_changes = [ami]
  }
}
