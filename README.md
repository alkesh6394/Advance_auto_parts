# Advance Auto Parts

Terraform for the same stack in three AWS accounts: dev, qa and prod.
Each folder under `environments/` is a separate root. The profile in `terraform.tfvars` picks the account. State is an S3 key for that env, locked with a lock file in the same bucket.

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

EC2: each entry is a private Amazon Linux 2023 box. No public IP and no SSH key. They share the Session Manager role. Leave `ami_id` empty and Terraform reads the current image from the public SSM parameter (`arm64` for t4g, `x86_64` otherwise). A later Amazon Linux release does not replace the instance. `subnet_index` picks a private subnet. Prod uses an Auto Scaling group instead of one instance. There is no load balancer, because nothing is listening on an application port yet.

S3: each entry is a bucket. Versioning, encryption, public access blocked, TLS only.

RDS: each entry is an Aurora PostgreSQL cluster in the private subnets. `instance_count` is how many instances that cluster has. Not public. Encrypted, its own parameter groups, daily backup window. RDS stores the master password in Secrets Manager. It is not in git.

## Before you run dev

You need Terraform 1.10 or newer, and the AWS CLI. State locking uses a lock file in the S3 bucket (`use_lockfile`). You do not create a DynamoDB table.

```bash
terraform version
aws --version
```

Dev uses the profile name `dev-profile`. That name is in `environments/dev/terraform.tfvars`. The S3 backend itself has no profile, so export the same name before `terraform init`.

```bash
export AWS_PROFILE=dev-profile
```

### Account guard

`aws_account_id` in `terraform.tfvars` is `000000000000` until you replace it. The provider will not apply in any other account.

```bash
aws sts get-caller-identity --profile dev-profile --query Account --output text
```

Put that 12 digit value in `aws_account_id`. The S3 bucket name gets this id on the end, so `advance-auto-parts-dev-data` becomes `advance-auto-parts-dev-data-<account id>`.

### AWS profile (`~/.aws`)

`~/.aws/credentials` holds the keys. `~/.aws/config` holds the region. Create the folder if it is not there.

```bash
mkdir -p ~/.aws
chmod 700 ~/.aws
```

`~/.aws/credentials`:

```ini
[dev-profile]
aws_access_key_id = YOUR_DEV_ACCESS_KEY
aws_secret_access_key = YOUR_DEV_SECRET_KEY
```

`~/.aws/config`:

```ini
[profile dev-profile]
region = us-east-1
output = json
```

The word `profile` is required in `config`. It is not used in `credentials`.

Lock the files down:

```bash
chmod 600 ~/.aws/credentials ~/.aws/config
```

Check the profile hits the dev account:

```bash
aws sts get-caller-identity --profile dev-profile
```

You should see the dev account id. If this fails, fix the keys before `terraform init`.

qa and prod are the same files, with `[qa-profile]` and `[prod-profile]`. Do not point dev-profile at the prod account.

### State bucket

Terraform will not create the state bucket. It has to exist in the dev account before init. The name in `environments/dev/backend.tf` is `your-tf-state-bucket-dev`. S3 names are global, so change that name if it is taken, and create the bucket you actually put in the file. Locking is a file in that bucket. No DynamoDB table.

```bash
aws s3api create-bucket \
  --bucket your-tf-state-bucket-dev \
  --region us-east-1 \
  --profile dev-profile

aws s3api put-bucket-versioning \
  --bucket your-tf-state-bucket-dev \
  --versioning-configuration Status=Enabled \
  --region us-east-1 \
  --profile dev-profile

aws s3api put-bucket-encryption \
  --bucket your-tf-state-bucket-dev \
  --server-side-encryption-configuration '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"}}]}' \
  --region us-east-1 \
  --profile dev-profile
```

qa uses `your-tf-state-bucket-qa` with `qa-profile`. Prod uses `your-tf-state-bucket-prod` with `prod-profile`.

## Run dev

From the repo. Do not run terraform at the repo root.

```bash
export AWS_PROFILE=dev-profile
cd environments/dev
terraform init
terraform plan
terraform apply
```

`init` downloads the AWS provider and connects the S3 backend. `plan` should show the VPC, one EC2 instance, one bucket, and one Aurora cluster. `apply` asks you to type `yes`.

If init says the bucket does not exist, the name in `backend.tf` and the bucket you created are different. If the provider says the account is not allowed, `aws_account_id` is still `000000000000` or it does not match `dev-profile`.

## After apply

Session Manager, from the same folder:

```bash
terraform output ssm_start_session
```

That prints one command per instance. Run the one you want. The instance has to show Online in Systems Manager first. In dev it gets out through the NAT gateway. Prod also has SSM interface endpoints. The AWS console path is EC2, select the instance, Connect, Session Manager. Port 22 is closed. There is no `key.pem`.

Prod does not print a session command, because the Auto Scaling group chooses the instance id after launch. Use the console, or `aws ssm describe-instance-information`.

The database password is the secret in `rds_secret_arns`. Open that ARN in Secrets Manager.

## qa and prod

Same steps, from `environments/qa` or `environments/prod`, with that env's profile and bucket. Set `aws_account_id` in that folder's tfvars. Prod has a NAT per AZ, a customer managed key, SSM endpoints, session logging, an Auto Scaling group, and an AWS Backup copy in `us-west-2`. It also has deletion protection and keeps a final snapshot. If you ever destroy prod a second time and the snapshot name already exists, bump `final_snapshot_suffix` in the tfvars first.

