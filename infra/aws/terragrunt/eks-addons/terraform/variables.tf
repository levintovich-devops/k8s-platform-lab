variable "aws_region" {
  description = "AWS region containing the EKS cluster."
  type        = string
}

variable "cluster_name" {
  description = "Name of the existing EKS cluster."
  type        = string
}

variable "ebs_csi_role_arn" {
  description = "Pod Identity role ARN for the EBS CSI managed add-on."
  type        = string
}

variable "lbc_role_arn" {
  description = "Pod Identity role ARN for AWS Load Balancer Controller."
  type        = string
}

variable "external_secrets_role_arn" {
  description = "Pod Identity role ARN for External Secrets Operator."
  type        = string
}
