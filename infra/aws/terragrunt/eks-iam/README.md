# Persistent EKS add-on IAM

This Terragrunt unit owns the Pod Identity roles and AWS Load Balancer
Controller policy independently from the temporary EKS cluster. Its separate
state is `eks-iam/terraform.tfstate`. It shares the existing Terragrunt
directory layout but must be excluded from temporary `run --all` apply/destroy
commands so those commands cannot delete the persistent IAM resources.

Apply this unit before `infra/aws/terragrunt/eks-addons`. The two role trusts
are scoped to the configured account and cluster name. The EBS CSI role gets
the AWS-managed `AmazonEBSCSIDriverPolicy`; the controller role gets the
upstream policy matching Helm chart 3.6.3.

## Existing IAM resources

Before planning, inspect the live IAM roles and policy and all Terraform states
that might already own them. If `AmazonEKSLoadBalancerControllerRole` or
`AWSLoadBalancerControllerIAMPolicy` already exists outside this state, import
it into this unit before applying. Do not apply a create plan for an existing
resource.

After `terragrunt init`, import existing resources (the default configuration
manages them):

```bash
terragrunt import 'aws_iam_role.load_balancer_controller[0]' AmazonEKSLoadBalancerControllerRole
terragrunt import 'aws_iam_policy.load_balancer_controller[0]' \
  "$(aws iam list-policies --scope Local \
    --query \"Policies[?PolicyName=='AWSLoadBalancerControllerIAMPolicy'].Arn | [0]\" \
    --output text)"
```

If the EBS CSI role already exists, import it too:

```bash
terragrunt import 'aws_iam_role.ebs_csi_driver[0]' AmazonEKS_EBS_CSI_DriverRole
```

Review the resulting plan carefully. Importing an existing role may update its
trust policy to the restricted EKS Pod Identity trust required by these
associations. For a role that must remain externally managed, set
`MANAGE_LBC_IAM_RESOURCES=false` or `MANAGE_EBS_CSI_ROLE=false`; reuse mode
expects the existing role trust and policy to already be correct. These
resources have `prevent_destroy` protection. If switching an already
imported resource to reuse mode, remove only that resource's ownership from
this state with `terragrunt state rm` before changing the mode.

The IAM unit does not create an EKS cluster, add-on, Ingress, or load balancer.
