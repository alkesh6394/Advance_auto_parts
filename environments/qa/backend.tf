terraform {
  backend "s3" {
    bucket       = "your-tf-state-bucket-qa"
    key          = "environments/qa/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}
