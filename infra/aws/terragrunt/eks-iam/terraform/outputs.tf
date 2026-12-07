output "ebs_csi_role_arn" {
  description = "IAM role ARN associated with the EBS CSI managed add-on."
  value       = local.ebs_csi_role_arn
}

output "load_balancer_controller_role_arn" {
  description = "IAM role ARN associated with AWS Load Balancer Controller."
  value       = local.lbc_role_arn
}

output "load_balancer_controller_policy_arn" {
  description = "IAM policy ARN attached to AWS Load Balancer Controller."
  value       = local.lbc_policy_arn
}

output "external_secrets_role_arn" {
  description = "IAM role ARN associated with External Secrets Operator."
  value       = local.external_secrets_role_arn
}
