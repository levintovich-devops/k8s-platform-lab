# EKS managed add-ons and Pod Identity associations

This temporary Terragrunt unit reuses the existing EKS cluster, VPC, and node
groups. It manages the EKS Pod Identity Agent and EBS CSI Driver as EKS managed
add-ons and creates their Pod Identity associations. It also creates the AWS
Load Balancer Controller Pod Identity association; the controller itself is
installed manually with Helm from the Bastion.

The IAM roles and controller policy are owned separately by
`infra/aws/terragrunt/eks-iam`. The non-add-on root apply includes that unit,
and this unit consumes its outputs through a Terragrunt dependency. The IAM
state is persistent and must be excluded from temporary destroy commands.
The controller Helm release is no longer managed by Terraform. A `removed`
block drops any prior Terraform state ownership without uninstalling the
release, so the existing Helm installation remains available for manual
management.

## Preflight existing resources

Inspect the live AWS APIs and all Terraform states before the first plan.
Check whether these resources already exist or are managed by another
Terraform state:

- `eks-pod-identity-agent` and `aws-ebs-csi-driver` EKS add-ons
- Pod Identity associations for `kube-system/ebs-csi-controller-sa` and
  `kube-system/aws-load-balancer-controller`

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
```

Do not import a resource still owned by another Terraform state until its old
state ownership has been migrated. Review the import and plan output for
existing configuration changes, especially managed add-on conflicts. The
add-on resources preserve settings on updates.

## Deployment order

The Terraform resources in this unit use the AWS API and do not require access
to the private Kubernetes endpoint. Apply in this order:

1. From the AWS administration environment, apply the non-add-on components
   from `infra/aws/terragrunt` with
   `terragrunt run --all --filter '!./eks-addons' apply`. This includes the
   persistent IAM unit.
2. After EKS, access, and both node groups are ready, apply this unit from the
   AWS administration environment.
3. From the Bastion, install AWS Load Balancer Controller with Helm. The
   existing Pod Identity association refers to the chart's service account:

   ```bash
   helm repo add eks https://aws.github.io/eks-charts
   helm repo update
   helm upgrade --install aws-load-balancer-controller eks/aws-load-balancer-controller \
     --namespace kube-system \
     --version 3.6.3 \
     --set clusterName=<cluster-name> \
     --set region=<aws-region> \
     --set vpcId=<vpc-id> \
     --set serviceAccount.create=true \
     --set serviceAccount.name=aws-load-balancer-controller
   ```

Replace the example placeholders with the configured EKS cluster name, AWS
region, and existing VPC ID. The chart creates the service account named in
the Pod Identity association.

Before destroying the EKS cluster, uninstall the manually managed controller
from the Bastion, then destroy this Terraform unit before running
`terragrunt run --all --filter '!./eks-addons' --filter '!./eks-iam' destroy`
from the temporary root. The persistent IAM unit is not part of that command.

The manually installed Helm release installs only the controller. No ALB,
Ingress, Service, demo application, DNS record, or hosted zone is created. An
ALB is provisioned only after a user manually creates an Ingress for the
controller to reconcile.

No AMD64/ARM64 node-group taints, workload tolerations, or affinity settings
are changed by this unit.
