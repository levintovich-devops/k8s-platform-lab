data "aws_caller_identity" "current" {}

data "aws_partition" "current" {}

data "aws_iam_policy_document" "ebs_csi_pod_identity_trust" {
  statement {
    actions = [
      "sts:AssumeRole",
      "sts:TagSession",
    ]

    principals {
      type        = "Service"
      identifiers = ["pods.eks.amazonaws.com"]
    }
  }
}

data "aws_iam_policy_document" "lbc_pod_identity_trust" {
  statement {
    actions = [
      "sts:AssumeRole",
      "sts:TagSession",
    ]

    principals {
      type        = "Service"
      identifiers = ["pods.eks.amazonaws.com"]
    }
  }
}

data "aws_iam_policy_document" "external_secrets_pod_identity_trust" {
  statement {
    actions = [
      "sts:AssumeRole",
      "sts:TagSession",
    ]

    principals {
      type        = "Service"
      identifiers = ["pods.eks.amazonaws.com"]
    }
  }
}

data "aws_iam_policy_document" "external_secrets_secrets_manager" {
  statement {
    actions = [
      "secretsmanager:DescribeSecret",
      "secretsmanager:GetSecretValue",
    ]

    resources = [
      "arn:${data.aws_partition.current.partition}:secretsmanager:${var.aws_region}:${data.aws_caller_identity.current.account_id}:secret:aws-lab-eks/*",
    ]
  }
}

locals {
  ebs_csi_role_name                     = "AmazonEKS_EBS_CSI_DriverRole"
  lbc_role_name                         = "AmazonEKSLoadBalancerControllerRole"
  lbc_policy_name                       = "AWSLoadBalancerControllerIAMPolicy"
  external_secrets_role_name            = "AmazonEKSExternalSecretsRole"
  external_secrets_policy_name          = "ExternalSecretsManagerReadOnlyPolicy"
  existing_lbc_policy_arn               = "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:policy/${local.lbc_policy_name}"
  existing_external_secrets_policy_arn = "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:policy/${local.external_secrets_policy_name}"
  ebs_csi_policy_arn                    = "arn:${data.aws_partition.current.partition}:iam::aws:policy/service-role/AmazonEBSCSIDriverPolicy"

  ebs_csi_role_arn = one(concat(
    aws_iam_role.ebs_csi_driver[*].arn,
    data.aws_iam_role.ebs_csi_driver[*].arn,
  ))

  lbc_role_arn = one(concat(
    aws_iam_role.load_balancer_controller[*].arn,
    data.aws_iam_role.load_balancer_controller[*].arn,
  ))

  lbc_policy_arn = one(concat(
    aws_iam_policy.load_balancer_controller[*].arn,
    data.aws_iam_policy.load_balancer_controller[*].arn,
  ))

  external_secrets_role_arn = one(concat(
    aws_iam_role.external_secrets[*].arn,
    data.aws_iam_role.external_secrets[*].arn,
  ))

  external_secrets_policy_arn = one(concat(
    aws_iam_policy.external_secrets[*].arn,
    data.aws_iam_policy.external_secrets[*].arn,
  ))
}

resource "aws_iam_role" "ebs_csi_driver" {
  count = var.manage_ebs_csi_role ? 1 : 0

  name               = local.ebs_csi_role_name
  assume_role_policy = data.aws_iam_policy_document.ebs_csi_pod_identity_trust.json

  tags = {
    ManagedBy = "Terraform"
    Purpose   = "EKS EBS CSI Pod Identity"
  }

  lifecycle {
    prevent_destroy = true
  }
}

data "aws_iam_role" "ebs_csi_driver" {
  count = var.manage_ebs_csi_role ? 0 : 1
  name  = local.ebs_csi_role_name
}

resource "aws_iam_role_policy_attachment" "ebs_csi_driver" {
  role       = local.ebs_csi_role_name
  policy_arn = local.ebs_csi_policy_arn

  depends_on = [
    aws_iam_role.ebs_csi_driver,
    data.aws_iam_role.ebs_csi_driver,
  ]
}

resource "aws_iam_role" "load_balancer_controller" {
  count = var.manage_lbc_iam_resources ? 1 : 0

  name               = local.lbc_role_name
  assume_role_policy = data.aws_iam_policy_document.lbc_pod_identity_trust.json

  tags = {
    ManagedBy = "Terraform"
    Purpose   = "EKS Load Balancer Controller Pod Identity"
  }

  lifecycle {
    prevent_destroy = true
  }
}

data "aws_iam_role" "load_balancer_controller" {
  count = var.manage_lbc_iam_resources ? 0 : 1
  name  = local.lbc_role_name
}

resource "aws_iam_policy" "load_balancer_controller" {
  count = var.manage_lbc_iam_resources ? 1 : 0

  name        = local.lbc_policy_name
  description = "Permissions for AWS Load Balancer Controller v3.6.3."
  policy      = file("${path.module}/aws-load-balancer-controller-policy.json")

  tags = {
    ManagedBy = "Terraform"
    Purpose   = "EKS Load Balancer Controller"
  }

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [description]
  }
}

data "aws_iam_policy" "load_balancer_controller" {
  count = var.manage_lbc_iam_resources ? 0 : 1
  arn   = local.existing_lbc_policy_arn
}

resource "aws_iam_role_policy_attachment" "load_balancer_controller" {
  role       = local.lbc_role_name
  policy_arn = local.lbc_policy_arn

  depends_on = [
    aws_iam_role.load_balancer_controller,
    data.aws_iam_role.load_balancer_controller,
  ]
}

resource "aws_iam_role" "external_secrets" {
  count = var.manage_external_secrets_iam_resources ? 1 : 0

  name               = local.external_secrets_role_name
  assume_role_policy = data.aws_iam_policy_document.external_secrets_pod_identity_trust.json

  tags = {
    ManagedBy = "Terraform"
    Purpose   = "EKS External Secrets Operator Pod Identity"
  }

  lifecycle {
    prevent_destroy = true
  }
}

data "aws_iam_role" "external_secrets" {
  count = var.manage_external_secrets_iam_resources ? 0 : 1
  name  = local.external_secrets_role_name
}

resource "aws_iam_policy" "external_secrets" {
  count = var.manage_external_secrets_iam_resources ? 1 : 0

  name        = local.external_secrets_policy_name
  description = "Read secret values from AWS Secrets Manager for External Secrets Operator."
  policy      = data.aws_iam_policy_document.external_secrets_secrets_manager.json

  tags = {
    ManagedBy = "Terraform"
    Purpose   = "EKS External Secrets Operator"
  }

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [description]
  }
}

data "aws_iam_policy" "external_secrets" {
  count = var.manage_external_secrets_iam_resources ? 0 : 1
  arn   = local.existing_external_secrets_policy_arn
}

resource "aws_iam_role_policy_attachment" "external_secrets" {
  role       = local.external_secrets_role_name
  policy_arn = local.external_secrets_policy_arn

  depends_on = [
    aws_iam_role.external_secrets,
    data.aws_iam_role.external_secrets,
  ]
}
