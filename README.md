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

EC2: each entry is a private Amazon Linux box. No public IP and no SSH. They share the Session Manager role. Leave `ami_id` empty for the latest Amazon Linux 2023 image, or set an ami id to pin it. `subnet_index` is which private subnet (0, 1 or 2). There is one key pair per env. After apply, save it as `key.pem`.

S3: each entry is a bucket. Versioning, encryption, public access blocked, TLS only.

RDS: each entry is an Aurora PostgreSQL cluster in the private subnets. `instance_count` is how many instances that cluster has. Not public. Encrypted, its own parameter groups, daily backup window. RDS stores the master password in Secrets Manager. It is not in git.

## Before you run dev

You need Terraform 1.5 or newer, and the AWS CLI.

```bash
terraform version
aws --version
```

Dev uses the profile name `dev-profile`. That name is in `environments/dev/terraform.tfvars` and in `environments/dev/backend.tf`. Both must match.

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

### State bucket and lock table

Terraform will not create these. They have to exist in the dev account before init. Names in `environments/dev/backend.tf`:

| What | Name |
|---|---|
| S3 bucket | `your-tf-state-bucket-dev` |
| DynamoDB lock table | `terraform-state-locks-dev` |
| State file key | `environments/dev/terraform.tfstate` |
| Region | `us-east-1` |

S3 bucket names are global. `your-tf-state-bucket-dev` is only a placeholder. If it is already taken, pick your own name and put that same name in `backend.tf`. Do not change anything else in that file.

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

Lock table. The partition key must be named `LockID`. Terraform expects that exact name.

```bash
aws dynamodb create-table \
  --table-name terraform-state-locks-dev \
  --attribute-definitions AttributeName=LockID,AttributeType=S \
  --key-schema AttributeName=LockID,KeyType=HASH \
  --billing-mode PAY_PER_REQUEST \
  --region us-east-1 \
  --profile dev-profile
```

Wait until the table is active:

```bash
aws dynamodb describe-table \
  --table-name terraform-state-locks-dev \
  --region us-east-1 \
  --profile dev-profile \
  --query Table.TableStatus
```

It should print `"ACTIVE"`.

qa uses `your-tf-state-bucket-qa` and `terraform-state-locks-qa` with `qa-profile`. Prod uses `your-tf-state-bucket-prod` and `terraform-state-locks-prod` with `prod-profile`.

## Run dev

From the repo, not from your home folder. Do not run terraform at the repo root.

```bash
cd environments/dev
terraform init
terraform plan
terraform apply
```

`init` downloads the AWS and TLS providers and connects the S3 backend. `plan` should show the VPC, one EC2 instance, one bucket, and one Aurora cluster. `apply` asks you to type `yes`.

If init says the bucket does not exist, the name in `backend.tf` and the bucket you created are different. If it says the profile cannot be found, the header in `~/.aws/credentials` is not `[dev-profile]`.

## After apply

Save the EC2 private key. Do not commit it. `*.pem` is already in `.gitignore`.

```bash
terraform output -raw ec2_private_key_pem > key.pem
chmod 400 key.pem
```

Session Manager, from the same folder:

```bash
terraform output ssm_start_session
```

That prints one command per instance. Run the one you want. The instance has to show Online in Systems Manager first. The agent gets out through the NAT gateway. The AWS console path is EC2, select the instance, Connect, Session Manager. Port 22 is closed, so `key.pem` is not how you log in from a laptop.

The database password is the secret in `rds_secret_arns`. Open that ARN in Secrets Manager.

## qa and prod

Same steps, from `environments/qa` or `environments/prod`, with that env's profile, bucket, and lock table. Prod has deletion protection on and keeps a final snapshot. Read the tfvars before you apply it.
