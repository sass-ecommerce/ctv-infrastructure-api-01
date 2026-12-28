terraform {
  # Los tests usan mock_provider (1.7 o superior).
  required_version = ">= 1.7.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.68.0"
    }
  }

  backend "s3" {}
}
