# Advance Auto Parts

Terraform for the same stack in three AWS accounts: dev, qa and prod.
Each folder under `environments/` is a separate root. The profile in `terraform.tfvars` picks the account. State is an S3 key for that env, with a DynamoDB lock.

## Layout

```
environments/dev
environments/qa
environments/prod
modules/networking
modules/ec2
modules/s3
modules/rds
```

An environment folder has `backend.tf`, `provider.tf`, `main.tf`, `variables.tf`, `outputs.tf` and `terraform.tfvars`. Change sizes and names in the tfvars, not in the modules.

## What it builds

Networking: one VPC, one public subnet, three private subnets, an internet gateway, one NAT gateway and the route tables. Flow logs are on unless you turn them off.

EC2: one Amazon Linux box in the first private subnet. No public IP and no SSH. The instance role is for Session Manager. Leave `ec2_ami_id` empty and it picks the latest Amazon Linux 2023 image. Set an ami id there if you want a fixed one.

S3: one bucket. Versioning, encryption, public access blocked, TLS only.

RDS: Aurora PostgreSQL in the private subnets. Not public. Encrypted, parameter groups, daily backup window. RDS stores the master password in Secrets Manager. It is not in git.

## First time

The state bucket and lock table in `backend.tf` are placeholders (`your-tf-state-bucket-dev` and the qa/prod names). Create those in the right account, or change the names, before `terraform init`.

CLI profiles used by the tfvars:

- dev-profile
- qa-profile
- prod-profile

## Run one env

```bash
cd environments/dev
terraform init
terraform plan
terraform apply
```

qa and prod are the same, just `cd` into that folder. Don't run terraform from the repo root.

Dev is the small one (one aurora instance, snapshots can be skipped). Prod has deletion protection on and keeps a final snapshot. Check the tfvars before you apply prod.

## After apply

Session into the instance:

```bash
terraform output -raw ssm_start_session
```

Run the command it prints. The instance has to show Online in Systems Manager first. The agent gets out through the NAT gateway.

The database password is the secret in `rds_secret_arn`.
