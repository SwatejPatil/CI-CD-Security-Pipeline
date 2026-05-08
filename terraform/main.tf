terraform {
  required_version = ">= 1.5"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

module "security_groups" {
  source      = "./modules/security-groups"
  vpc_id      = var.vpc_id
  environment = var.environment
}

module "iam" {
  source      = "./modules/iam"
  environment = var.environment
}

module "jenkins_ec2" {
  source             = "./modules/ec2"
  ami_id             = var.ami_id
  instance_type      = var.instance_type
  subnet_id          = var.subnet_id
  security_group_ids = [module.security_groups.jenkins_sg_id]
  iam_instance_profile = module.iam.jenkins_profile_name
  environment        = var.environment
  key_name           = var.key_name
  user_data          = file("${path.module}/user_data.sh")
}
