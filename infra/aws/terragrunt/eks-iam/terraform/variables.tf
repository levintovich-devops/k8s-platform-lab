variable "aws_region" {
  description = "AWS region containing the EKS cluster."
  type        = string
}

variable "cluster_name" {
  description = "EKS cluster name allowed to use the Pod Identity roles."
  type        = string
}

variable "manage_ebs_csi_role" {
  description = "Manage the EBS CSI role in this state; import an existing role first."
  type        = bool
  default     = true
}

variable "manage_lbc_iam_resources" {
  description = "Manage the load balancer controller role and policy in this state; import existing resources first."
  type        = bool
  default     = true
}
