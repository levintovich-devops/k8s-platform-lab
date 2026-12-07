# Persistent EKS add-on IAM

This Terragrunt unit owns the Pod Identity roles and AWS Load Balancer
Controller and External Secrets Operator policies independently from the
temporary EKS cluster. Its separate state is `eks-iam/terraform.tfstate`. Its
independent state keeps the IAM resources intact while the temporary EKS
cluster is destroyed and recreated. Normal `run --all apply` includes this
unit; normal temporary `run --all destroy` excludes it.

The normal deployment applies this unit from the Terragrunt root alongside the
other non-add-on components. `eks-addons` depends on this unit and is applied
later from a runner that can reach the private EKS API. The EBS CSI, Load
Balancer Controller, and External Secrets Operator roles use EKS Pod Identity.
The EBS CSI role gets the AWS-managed `AmazonEBSCSIDriverPolicy`; the
controller role gets the policy document matching Helm chart 3.6.3.

## Existing IAM resources

The IAM roles and policy are managed resources in this unit and protected by
`prevent_destroy`. The current state already owns the EBS CSI role and the
imported Load Balancer Controller role and policy. Continue using this state;
do not import them again or switch the `MANAGE_*` variables during ordinary
deployments or cluster destroy/recreate cycles.

For a one-time adoption only, inspect all Terraform states and the live IAM
resources first. If an existing resource is not owned by any state, import it
into this unit before applying; do not apply a create plan for an existing
resource. Never import an object still owned by another state without first
migrating its ownership.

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

If the External Secrets Operator role or policy already exists outside this
state, import it before applying:

```bash
terragrunt import 'aws_iam_role.external_secrets[0]' AmazonEKSExternalSecretsRole
terragrunt import 'aws_iam_policy.external_secrets[0]' \
  'arn:aws:iam::<account-id>:policy/ExternalSecretsManagerReadOnlyPolicy'
```

Review an adoption plan carefully: importing a role can update its trust
policy to the configured EKS Pod Identity trust required by these associations.
For an externally managed role, the corresponding `MANAGE_*` variable can be
set to `false` so this unit reads it as a data source; that is an explicit
ownership transition, not part of the ordinary deployment or teardown flow.

The Load Balancer Controller policy's description is intentionally ignored.
AWS does not support changing an existing managed policy's description, and
the provider otherwise plans a replacement when the imported description
differs from the configured description. The policy document remains managed
and can be updated in place; `prevent_destroy` continues to guard the policy
and role resources.

The External Secrets Operator role trusts the EKS Pod Identity service
principal. Its managed policy allows `secretsmanager:GetSecretValue` and
`secretsmanager:DescribeSecret` only for secrets whose names start with
`aws-lab-eks/` in the configured AWS account and region. It does not grant
discovery through `ListSecrets` or decrypt customer-managed KMS keys. The role
and policy are protected by
`prevent_destroy` and can be read as data sources by setting
`MANAGE_EXTERNAL_SECRETS_IAM_RESOURCES=false` only when they are externally
managed.

The IAM unit does not create an EKS cluster, add-on, Helm release, Ingress, or
load balancer.
