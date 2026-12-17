terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    tls = {
      source  = "hashicorp/tls"
      version = "~> 4.0"
    }
  }

  backend "s3" {
    bucket         = "your-tf-state-bucket-qa"
    key            = "environments/qa/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "terraform-state-locks-qa"
    encrypt        = true
    profile        = "qa-profile"
  }
}
