data "aws_iam_policy_document" "node_assume_role" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "arm_nodes" {
  name               = "${var.cluster_name}-arm64-poc-nodes"
  assume_role_policy = data.aws_iam_policy_document.node_assume_role.json

  tags = {
    Environment = "lab"
    ManagedBy   = "Terraform"
  }
}

resource "aws_iam_role_policy_attachment" "worker" {
  role       = aws_iam_role.arm_nodes.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy"
}

resource "aws_iam_role_policy_attachment" "ecr" {
  role       = aws_iam_role.arm_nodes.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryPullOnly"
}

resource "aws_iam_role_policy_attachment" "cni" {
  role       = aws_iam_role.arm_nodes.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"
}

resource "aws_eks_node_group" "arm64" {
  cluster_name    = var.cluster_name
  node_group_name = "${var.cluster_name}-arm64-poc"
  node_role_arn   = aws_iam_role.arm_nodes.arn
  subnet_ids      = var.subnet_ids
  instance_types  = [var.instance_type]
  ami_type        = "AL2023_ARM_64_STANDARD"
  version         = var.kubernetes_version
  capacity_type   = "ON_DEMAND"

  scaling_config {
    min_size     = 1
    desired_size = 1
    max_size     = 1
  }

  taint {
    key    = "arch"
    value  = "arm64"
    effect = "NO_SCHEDULE"
  }

  labels = {
    workload = "arm64-poc"
  }

  tags = {
    Environment = "lab"
    ManagedBy   = "Terraform"
    Purpose     = "multi-arch-poc"
  }

  depends_on = [
    aws_iam_role_policy_attachment.worker,
    aws_iam_role_policy_attachment.ecr,
    aws_iam_role_policy_attachment.cni,
  ]
}
