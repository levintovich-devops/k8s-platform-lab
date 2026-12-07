variable "aws_region" {
  description = "AWS region containing the EKS cluster."
  type        = string
}

variable "cluster_name" {
  description = "EKS cluster name allowed to use the Pod Identity roles."
  type        = string
}

variable "manage_ebs_csi_role" {
  description = "Manage the EBS CSI role in this state; set false only when the role is externally managed."
  type        = bool
  default     = true
}

variable "manage_lbc_iam_resources" {
  description = "Manage the load balancer controller role and policy in this state; set false only when they are externally managed."
  type        = bool
  default     = true
}

variable "manage_external_secrets_iam_resources" {
  description = "Manage the External Secrets Operator role and policy in this state; set false only when they are externally managed."
  type        = bool
  default     = true
}
