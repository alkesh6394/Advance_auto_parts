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

EC2, S3 and RDS are maps in `terraform.tfvars`. One key is one resource. Add another key when you need another one.

EC2: each entry is a private Amazon Linux box. No public IP and no SSH. They share the Session Manager role. Leave `ami_id` empty for the latest Amazon Linux 2023 image, or set an ami id to pin it. `subnet_index` is which private subnet (0, 1 or 2).

S3: each entry is a bucket. Versioning, encryption, public access blocked, TLS only.

RDS: each entry is an Aurora PostgreSQL cluster in the private subnets. `instance_count` is how many instances that cluster has. Not public. Encrypted, its own parameter groups, daily backup window. RDS stores the master password in Secrets Manager. It is not in git.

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

Session into an instance:

```bash
terraform output ssm_start_session
```

That prints one command per instance. Run the one you want. The instance has to show Online in Systems Manager first. The agent gets out through the NAT gateway.

The database passwords are in `rds_secret_arns`.
