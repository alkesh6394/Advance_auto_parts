resource "aws_s3_bucket" "app_data" {
  #checkov:skip=CKV_AWS_144:This bucket is not replicated to another region
  #checkov:skip=CKV2_AWS_62:Event notifications are not used
  #checkov:skip=CKV_AWS_18:Access logging is not required for this app bucket
  #checkov:skip=CKV_AWS_21:Versioning is set per bucket in tfvars
  #checkov:skip=CKV2_AWS_27:Encryption is set on the bucket; SSE-S3 unless a CMK is passed

  for_each = var.buckets

  bucket        = each.value.bucket_name
  force_destroy = each.value.force_destroy
  tags          = { Name = each.value.bucket_name }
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
      sse_algorithm     = var.kms_key_arn != "" ? "aws:kms" : "AES256"
      kms_master_key_id = var.kms_key_arn != "" ? var.kms_key_arn : null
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

resource "aws_s3_bucket_lifecycle_configuration" "app_data" {
  for_each = var.buckets

  bucket = aws_s3_bucket.app_data[each.key].id

  rule {
    id     = "expire-old-versions"
    status = "Enabled"

    filter {}

    noncurrent_version_expiration {
      noncurrent_days = 90
    }

    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }
  }

  depends_on = [aws_s3_bucket_versioning.app_data]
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
