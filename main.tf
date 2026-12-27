terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }

    helm = {
      source  = "hashicorp/helm"
      version = "~> 3.0"
    }

    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.38"
    }
  }
}

provider "aws" {
  region = "us-west-2"
}

locals {
  eks_auth = {
    api_version = "client.authentication.k8s.io/v1beta1"
    command     = "aws"
    args        = ["eks", "get-token", "--region", "us-west-2", "--cluster-name", module.eks.cluster_name]
  }
}

provider "kubernetes" {
  host                   = module.eks.cluster_endpoint
  cluster_ca_certificate = base64decode(module.eks.cluster_certificate_authority)

  exec {
    api_version = local.eks_auth.api_version
    command     = local.eks_auth.command
    args        = local.eks_auth.args
  }
}

provider "helm" {
  kubernetes = {
    host                   = module.eks.cluster_endpoint
    cluster_ca_certificate = base64decode(module.eks.cluster_certificate_authority)
    exec                   = local.eks_auth
  }
}

variable "github_username" {
  description = "GitHub user that pushes to the GitOps repository"
  type        = string
  default     = "vladyslavkavunets"
}

variable "github_token" {
  description = "GitHub token with write access to the GitOps repository"
  type        = string
  sensitive   = true
}

variable "use_aurora" {
  description = "Create an Aurora cluster instead of a single RDS instance"
  type        = bool
  default     = false
}

module "s3_backend" {
  source      = "./modules/s3-backend"
  bucket_name = "vladyslavkavunets-tfstate-final-project"
  table_name  = "terraform-locks-final-project"
}

module "vpc" {
  source             = "./modules/vpc"
  vpc_cidr_block     = "10.0.0.0/16"
  public_subnets     = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
  private_subnets    = ["10.0.4.0/24", "10.0.5.0/24", "10.0.6.0/24"]
  availability_zones = ["us-west-2a", "us-west-2b", "us-west-2c"]
  vpc_name           = "final-project-vpc"
}

module "rds" {
  source              = "./modules/rds"
  name                = "final-project"
  use_aurora          = var.use_aurora
  engine              = "postgres"
  engine_version      = "17"
  instance_class      = "db.t3.medium"
  multi_az            = false
  vpc_id              = module.vpc.vpc_id
  subnet_ids          = module.vpc.private_subnet_ids
  allowed_cidr_blocks = ["10.0.4.0/24", "10.0.5.0/24", "10.0.6.0/24"]
}

module "eks" {
  source             = "./modules/eks"
  cluster_name       = "final-project-eks"
  cluster_version    = "1.35"
  subnet_ids         = concat(module.vpc.public_subnet_ids, module.vpc.private_subnet_ids)
  node_subnet_ids    = module.vpc.private_subnet_ids
  node_instance_type = "t3.large"
  node_desired_size  = 2
  node_min_size      = 2
  node_max_size      = 3

  depends_on = [module.vpc]
}

module "ecr" {
  source               = "./modules/ecr"
  ecr_name             = "final-project-django-app"
  scan_on_push         = true
  oidc_provider_arn    = module.eks.oidc_provider_arn
  oidc_issuer          = module.eks.oidc_issuer
  push_service_account = "jenkins:jenkins-agent"
}

module "jenkins" {
  source                = "./modules/jenkins"
  github_username       = var.github_username
  github_token          = var.github_token
  image_push_repository = module.ecr.repository_url
  image_pull_repository = module.ecr.repository_url
  agent_role_arn        = module.ecr.push_role_arn

  depends_on = [module.eks]
}

module "argo_cd" {
  source = "./modules/argo_cd"

  depends_on = [module.eks]
}

module "monitoring" {
  source = "./modules/monitoring"

  depends_on = [module.eks]
}
