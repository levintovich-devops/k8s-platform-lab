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
    key          = "eks-iam/terraform.tfstate"
    region       = local.shared_backend_config.region
    encrypt      = include.common.locals.temporary_state_encryption
    use_lockfile = local.shared_backend_config.use_lockfile
  }
}

inputs = {
  aws_region                           = local.shared_backend_config.region
  cluster_name                         = local.cluster_name
  manage_ebs_csi_role                  = get_env("MANAGE_EBS_CSI_ROLE", "true") == "true"
  manage_lbc_iam_resources             = get_env("MANAGE_LBC_IAM_RESOURCES", "true") == "true"
  manage_external_secrets_iam_resources = get_env("MANAGE_EXTERNAL_SECRETS_IAM_RESOURCES", "true") == "true"
}
