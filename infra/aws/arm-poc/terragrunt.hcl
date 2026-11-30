# Separate Terragrunt root: excluded from infra/aws/terragrunt run --all.
include "common" {
  path   = "../terragrunt/common.hcl"
  expose = true
}

locals {
  backend = include.common.locals.shared_backend_config
}

terraform {
  source = "${get_terragrunt_dir()}/terraform"
}

remote_state {
  backend = "s3"
  config = {
    bucket       = local.backend.bucket
    key          = "eks-arm-poc/terraform.tfstate"
    region       = local.backend.region
    encrypt      = include.common.locals.temporary_state_encryption
    use_lockfile = local.backend.use_lockfile
  }
}

dependency "eks" {
  config_path = "../terragrunt/eks"
}

dependency "amd64_nodes" {
  config_path = "../terragrunt/eks-node-group"
}

inputs = {
  aws_region   = local.backend.region
  cluster_name = dependency.eks.outputs.cluster_name
  subnet_ids   = dependency.eks.outputs.node_subnet_ids
}
