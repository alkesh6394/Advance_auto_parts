resource "aws_s3_bucket" "app_data" {
  for_each = var.buckets

  bucket        = each.value.bucket_name
  force_destroy = each.value.force_destroy
  tags          = merge(var.tags, { Name = each.value.bucket_name, Env = var.environment })
}

resource "aws_s3_bucket_ownership_controls" "app_data" {
  for_each = var.buckets

  bucket = aws_s3_bucket.app_data[each.key].id
  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_versioning" "app_data" {
  for_each = var.buckets

  bucket = aws_s3_bucket.app_data[each.key].id
  versioning_configuration {
    status = each.value.versioning_enabled ? "Enabled" : "Suspended"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "app_data" {
  for_each = var.buckets

  bucket = aws_s3_bucket.app_data[each.key].id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
    bucket_key_enabled = true
  }
}

resource "aws_s3_bucket_public_access_block" "app_data" {
  for_each = var.buckets

  bucket                  = aws_s3_bucket.app_data[each.key].id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_policy" "tls" {
  for_each = var.buckets

  bucket = aws_s3_bucket.app_data[each.key].id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "DenyInsecureTransport"
      Effect    = "Deny"
      Principal = "*"
      Action    = "s3:*"
      Resource = [
        aws_s3_bucket.app_data[each.key].arn,
        "${aws_s3_bucket.app_data[each.key].arn}/*"
      ]
      Condition = {
        Bool = { "aws:SecureTransport" = "false" }
      }
    }]
  })
  depends_on = [aws_s3_bucket_public_access_block.app_data]
}
