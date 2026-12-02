data "terraform_remote_state" "bastion" {
  backend = "s3"

  config = {
    bucket = var.state_bucket
    key    = var.bastion_state_key
    region = var.aws_region
  }
}

data "terraform_remote_state" "eks" {
  backend = "s3"

  config = {
    bucket = var.state_bucket
    key    = var.eks_state_key
    region = var.aws_region
  }
}

data "aws_partition" "current" {}

data "aws_caller_identity" "current" {}

locals {
  cluster_name                 = data.terraform_remote_state.eks.outputs.cluster_name
  addon_arn                    = "arn:${data.aws_partition.current.partition}:eks:${var.aws_region}:${data.aws_caller_identity.current.account_id}:addon/${local.cluster_name}/*"
  pod_identity_association_arn = "arn:${data.aws_partition.current.partition}:eks:${var.aws_region}:${data.aws_caller_identity.current.account_id}:podidentityassociation/${local.cluster_name}/*"
  addon_state_keys = [
    "eks-addons/terraform.tfstate",
    "eks-iam/terraform.tfstate",
    "eks/terraform.tfstate",
    "infra/terraform.tfstate",
  ]
}

data "aws_iam_policy_document" "bastion_eks_describe" {
  statement {
    actions   = ["eks:DescribeCluster"]
    resources = [data.terraform_remote_state.eks.outputs.cluster_arn]
  }
}

data "aws_iam_policy_document" "bastion_eks_addons" {
  statement {
    actions   = ["eks:ListAddons"]
    resources = [data.terraform_remote_state.eks.outputs.cluster_arn]
  }

  statement {
    actions = ["eks:CreateAddon"]
    resources = [
      data.terraform_remote_state.eks.outputs.cluster_arn,
      local.addon_arn,
    ]
  }

  statement {
    actions   = ["eks:ListPodIdentityAssociations"]
    resources = [data.terraform_remote_state.eks.outputs.cluster_arn]
  }

  statement {
    actions = ["eks:CreatePodIdentityAssociation"]
    resources = [
      data.terraform_remote_state.eks.outputs.cluster_arn,
      local.pod_identity_association_arn,
    ]
  }

  statement {
    actions = [
      "eks:DescribeAddon",
      "eks:UpdateAddon",
      "eks:DeleteAddon",
    ]
    resources = [
      data.terraform_remote_state.eks.outputs.cluster_arn,
      local.addon_arn,
    ]
  }

  statement {
    actions = [
      "eks:DescribePodIdentityAssociation",
      "eks:UpdatePodIdentityAssociation",
      "eks:DeletePodIdentityAssociation",
    ]
    resources = [
      data.terraform_remote_state.eks.outputs.cluster_arn,
      local.pod_identity_association_arn,
    ]
  }

  statement {
    actions   = ["eks:DescribeAddonVersions"]
    resources = ["*"]
  }

  statement {
    actions = ["iam:PassRole"]
    resources = [
      "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:role/AmazonEKS_EBS_CSI_DriverRole",
      "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:role/AmazonEKSLoadBalancerControllerRole",
    ]

    condition {
      test     = "StringEquals"
      variable = "iam:PassedToService"
      values   = ["pods.eks.amazonaws.com"]
    }
  }
}

data "aws_iam_policy_document" "bastion_addon_state" {
  statement {
    actions   = ["s3:ListBucket"]
    resources = ["arn:${data.aws_partition.current.partition}:s3:::${var.state_bucket}"]

    condition {
      test     = "StringLike"
      variable = "s3:prefix"
      values   = [for key in local.addon_state_keys : "${key}*"]
    }
  }

  statement {
    actions = [
      "s3:GetObject",
      "s3:PutObject",
      "s3:DeleteObject",
    ]
    resources = [
      for key in local.addon_state_keys :
      "arn:${data.aws_partition.current.partition}:s3:::${var.state_bucket}/${key}*"
    ]
  }
}

resource "aws_iam_role_policy" "bastion_eks_describe" {
  name   = "${data.terraform_remote_state.eks.outputs.cluster_name}-describe"
  role   = element(reverse(split("/", data.terraform_remote_state.bastion.outputs.iam_role_arn)), 0)
  policy = data.aws_iam_policy_document.bastion_eks_describe.json
}

resource "aws_iam_role_policy" "bastion_eks_addons" {
  name   = "${local.cluster_name}-addon-management"
  role   = element(reverse(split("/", data.terraform_remote_state.bastion.outputs.iam_role_arn)), 0)
  policy = data.aws_iam_policy_document.bastion_eks_addons.json
}

resource "aws_iam_role_policy" "bastion_addon_state" {
  name   = "${local.cluster_name}-addon-state"
  role   = element(reverse(split("/", data.terraform_remote_state.bastion.outputs.iam_role_arn)), 0)
  policy = data.aws_iam_policy_document.bastion_addon_state.json
}

resource "aws_eks_access_entry" "bastion" {
  cluster_name  = data.terraform_remote_state.eks.outputs.cluster_name
  principal_arn = data.terraform_remote_state.bastion.outputs.iam_role_arn
  type          = "STANDARD"
}

resource "aws_eks_access_policy_association" "bastion_cluster_admin" {
  cluster_name  = aws_eks_access_entry.bastion.cluster_name
  principal_arn = aws_eks_access_entry.bastion.principal_arn
  policy_arn    = "arn:${data.aws_partition.current.partition}:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"

  access_scope {
    type = "cluster"
  }
}

resource "aws_vpc_security_group_ingress_rule" "bastion_eks_api" {
  security_group_id            = data.terraform_remote_state.eks.outputs.cluster_security_group_id
  referenced_security_group_id = data.terraform_remote_state.bastion.outputs.security_group_id
  description                  = "Allow Bastion HTTPS access to the private EKS API"
  ip_protocol                  = "tcp"
  from_port                    = 443
  to_port                      = 443
}
