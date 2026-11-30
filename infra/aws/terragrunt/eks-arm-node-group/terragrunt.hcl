include "common" {
  path   = find_in_parent_folders("common.hcl")
  expose = true
}

locals {
  shared_backend_config = include.common.locals.shared_backend_config
  cluster_name          = get_env("EKS_CLUSTER_NAME", "aws-lab-eks")
  arm_instance_type     = get_env("EKS_ARM_INSTANCE_TYPE", "t4g.small")
}

terraform {
  source = "${get_terragrunt_dir()}/terraform"
}

remote_state {
  backend = "s3"
  config = {
    bucket       = local.shared_backend_config.bucket
    key          = "eks-arm-node-group/terraform.tfstate"
    region       = local.shared_backend_config.region
    encrypt      = include.common.locals.temporary_state_encryption
    use_lockfile = local.shared_backend_config.use_lockfile
  }
}

dependency "eks" {
  config_path = "../eks"

  # The EKS state has no outputs before its first apply.
  # Mock values allow init/plan of the full unapplied stack.
  # Apply must use the real EKS outputs after the dependency is created.
  mock_outputs_allowed_terraform_commands = ["init", "validate", "plan"]
  mock_outputs = {
    cluster_name       = local.cluster_name
    cluster_version    = get_env("EKS_KUBERNETES_VERSION", "1.35")
    node_subnet_ids    = ["subnet-00000000000000001", "subnet-00000000000000002"]
  }
}

dependencies {
  paths = ["../eks-node-group"]
}

inputs = {
  aws_region         = local.shared_backend_config.region
  cluster_name       = dependency.eks.outputs.cluster_name
  kubernetes_version = dependency.eks.outputs.cluster_version
  subnet_ids         = dependency.eks.outputs.node_subnet_ids
  instance_type      = local.arm_instance_type
}
