terraform {
  required_version = ">= 1.5.0"

  backend "s3" {
    bucket  = "rutalimpia-tfstate-801617763797"
    key     = "ep3/terraform.tfstate"
    region  = "us-east-1"
    encrypt = true
  }

  required_providers {
    aws     = { source = "hashicorp/aws", version = "~> 5.0" }
    archive = { source = "hashicorp/archive", version = "~> 2.4" }
  }
}
provider "aws" {
  region = var.region
}
