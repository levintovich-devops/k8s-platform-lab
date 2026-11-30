output "node_group_name" {
  value = aws_eks_node_group.arm64.node_group_name
}

output "node_role_arn" {
  value = aws_iam_role.arm_nodes.arn
}
