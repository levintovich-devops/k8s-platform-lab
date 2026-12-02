include "common" {
  path   = find_in_parent_folders("common.hcl")
  expose = true
}

locals {
  shared_backend_config = include.common.locals.shared_backend_config
  cluster_name          = get_env("EKS_CLUSTER_NAME", "aws-lab-eks")
}

terraform {
  source = "${get_terragrunt_dir()}/terraform"
}

remote_state {
  backend = "s3"
  config = {
    bucket       = local.shared_backend_config.bucket
    key          = "eks-addons/terraform.tfstate"
    region       = local.shared_backend_config.region
    encrypt      = include.common.locals.temporary_state_encryption
    use_lockfile = local.shared_backend_config.use_lockfile
  }
}

dependency "eks" {
  config_path = "../eks"
}

dependency "iam" {
  config_path = "../eks-iam"
}

dependencies {
  paths = ["../eks-node-group", "../eks-arm-node-group"]
}

inputs = {
  aws_region        = local.shared_backend_config.region
  state_bucket      = local.shared_backend_config.bucket
  eks_state_key     = "eks/terraform.tfstate"
  cluster_name      = dependency.eks.outputs.cluster_name
  ebs_csi_role_arn  = dependency.iam.outputs.ebs_csi_role_arn
  lbc_role_arn      = dependency.iam.outputs.load_balancer_controller_role_arn
  lbc_chart_version = "3.6.3"
}
