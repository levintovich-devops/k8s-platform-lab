# EKS managed add-ons and Load Balancer Controller

This temporary Terragrunt unit reuses the existing EKS cluster, VPC, and node
groups. It manages the EKS Pod Identity Agent and EBS CSI Driver as EKS managed
add-ons, creates their Pod Identity associations, and installs AWS Load
Balancer Controller from the pinned `aws-load-balancer-controller` chart
version `3.6.3`.

The IAM roles and controller policy are owned separately by
`infra/aws/terragrunt/eks-iam`. Apply that persistent IAM unit first. It has a
separate state and must be excluded from temporary all-component
apply/destroy commands.

## Preflight existing resources

Inspect the live AWS APIs and all Terraform states before the first plan.
Check whether these resources already exist or are managed by another
Terraform state:

- `eks-pod-identity-agent` and `aws-ebs-csi-driver` EKS add-ons
- Pod Identity associations for `kube-system/ebs-csi-controller-sa` and
  `kube-system/aws-load-balancer-controller`
- Any existing `aws-load-balancer-controller` Helm release

If any are already present but unmanaged by this unit, import them before
planning to avoid duplicate creation. EKS add-on import IDs are
`<cluster-name>:<addon-name>`. Pod Identity association import IDs are
`<cluster-name>,<association-id>`; obtain association IDs with
`aws eks list-pod-identity-associations`. For example:

```bash
terragrunt import aws_eks_addon.pod_identity_agent \
  '<cluster-name>:eks-pod-identity-agent'
terragrunt import aws_eks_addon.ebs_csi_driver \
  '<cluster-name>:aws-ebs-csi-driver'
terragrunt import aws_eks_pod_identity_association.ebs_csi_driver \
  '<cluster-name>,<ebs-association-id>'
terragrunt import aws_eks_pod_identity_association.load_balancer_controller \
  '<cluster-name>,<controller-association-id>'
terragrunt import helm_release.load_balancer_controller \
  'kube-system/aws-load-balancer-controller'
```

Do not import a resource still owned by another Terraform state until its old
state ownership has been migrated. Review the import and plan output for
existing configuration changes, especially managed add-on conflicts. The
add-on resources preserve settings on updates.

## Private API access and order

The EKS endpoint is private-only. The Helm provider uses the existing EKS
endpoint and CA outputs and authenticates with `aws eks get-token`; it does not
enable public endpoint access or create a tunnel. Run this unit from the
existing Bastion or another runner inside the VPC that can reach the private
API on TCP/443 and has AWS credentials, Terraform/Terragrunt, and access to
the shared state bucket. The Bastion receives scoped EKS add-on, Pod Identity,
and state-bucket permissions from `eks-access`.

Apply in this order:

1. Apply `infra/aws/terragrunt/eks-iam` separately.
2. From the AWS administration environment, apply the temporary infrastructure
   except both persistent IAM and this unit with
   `terragrunt run --all --filter '!./eks-addons' --filter '!./eks-iam' apply`
   from `infra/aws/terragrunt`.
3. After EKS, access, and both node groups are ready, apply this unit from the
   Bastion or another private runner.

Destroy this unit from the private runner before running
`terragrunt run --all --filter '!./eks-addons' --filter '!./eks-iam' destroy`
from the temporary root. The persistent IAM unit is not part of that command.

The Helm release installs only the controller. No ALB, Ingress, Service, demo
application, DNS record, or hosted zone is created. An ALB is provisioned only
after a user manually creates an Ingress for the controller to reconcile.

No AMD64/ARM64 node-group taints, workload tolerations, or affinity settings
are changed by this unit.
