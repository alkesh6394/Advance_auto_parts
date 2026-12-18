terraform {
  backend "s3" {
    bucket       = "your-tf-state-bucket-prod"
    key          = "environments/prod/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}
