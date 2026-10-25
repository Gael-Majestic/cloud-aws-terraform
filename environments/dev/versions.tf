terraform {
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  # Remote state in S3 with native state locking (use_lockfile, Terraform 1.10+), so no DynamoDB
  # table is needed. The bucket and key are supplied at init time, keeping account details out of
  # the code:  terraform init -backend-config=backend.hcl   (see backend.hcl.example)
  backend "s3" {}
}
