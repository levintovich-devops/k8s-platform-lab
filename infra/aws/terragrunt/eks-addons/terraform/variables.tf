variable "aws_region" {
  description = "AWS region containing the EKS cluster."
  type        = string
}

variable "state_bucket" {
  description = "S3 bucket containing the EKS Terraform state."
  type        = string
}

variable "eks_state_key" {
  description = "S3 key containing the EKS Terraform state."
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

variable "lbc_chart_version" {
  description = "Pinned AWS Load Balancer Controller Helm chart version."
  type        = string
}
