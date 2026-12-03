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

## Repeatable deployment: Terraform, Helm, NGINX, ALB

The EKS API is **private-only**. Run Terraform/Terragrunt from the
`platform-tools` VM (AWS SSO), and run Kubernetes/Helm commands on the
SSM-managed **Bastion** after the cluster is ready.

### 1. Create temporary AWS infrastructure (platform-tools VM)

From `/workspace/k8s-platform-lab/infra/aws/terragrunt`:

```bash
aws sso login --profile devops-admin --use-device-code --no-browser
terragrunt run --all --filter '!./eks-addons' apply
```

This includes `eks-iam`, whose IAM roles/policy intentionally persist across
cluster recreations. Wait until the EKS cluster and both node groups are ready.
Then apply the AWS-managed add-ons and Pod Identity associations:

```bash
cd eks-addons
terragrunt apply
```

The add-ons are `eks-pod-identity-agent` and `aws-ebs-csi-driver`.
Terraform also configures the Pod Identity association for
`kube-system/aws-load-balancer-controller`. **Terraform does not install
the Helm controller or any application Ingress.**

### 2. Install AWS Load Balancer Controller (Bastion)

Connect to the Bastion through AWS Systems Manager Session Manager.
Verify `kubectl get nodes` works before installing Helm resources.
The chart version below is the **Helm chart version** used successfully in
this lab, not the controller application version:

```bash
helm repo add eks https://aws.github.io/eks-charts
helm repo update
helm upgrade --install aws-load-balancer-controller eks/aws-load-balancer-controller \
  --namespace kube-system \
  --version 1.14.0 \
  --set clusterName=aws-lab-eks \
  --set region=eu-north-1 \
  --set serviceAccount.create=true \
  --set serviceAccount.name=aws-load-balancer-controller \
  --set vpcId="$(aws eks describe-cluster --name aws-lab-eks --region eu-north-1 --query 'cluster.resourcesVpcConfig.vpcId' --output text)"
```

```bash
kubectl get deployment aws-load-balancer-controller -n kube-system
kubectl get pods -n kube-system
```

The controller uses **EKS Pod Identity**, not a Helm-created IAM role.
The `eks-iam` Terraform roles must trust `pods.eks.amazonaws.com` with
`sts:AssumeRole` and `sts:TagSession`. Do not add restrictive
`aws:SourceAccount`/`aws:SourceArn` conditions to these Pod Identity trust
policies: this lab previously failed with `AccessDeniedException` when those
conditions were present.

### 3. Deploy the NGINX demo and Ingress (Bastion)

Use the Kubernetes manifest files from your working checkout. The
`nginx-alb.yaml` manifest used in the lab creates the Ingress named
`nginx-alb`; apply the NGINX Deployment and Service manifests first if
they are stored separately. Do not create the Ingress before its backend
Service exists.

```bash
kubectl apply -f nginx-alb.yaml
kubectl get deployments
kubectl get services
kubectl get ingress nginx-alb
```

The demo Deployment is `nginx-alb-demo` (2 replicas). Wait for the
Ingress `ADDRESS` to be populated, then check **EC2 > Load Balancers**
and the ALB Target Group in AWS Console. Test the ALB DNS name in a browser.
The ALB is internet-facing even though the EKS Kubernetes API is private.

Optional rolling-update check:

```bash
kubectl set image deployment/nginx-alb-demo nginx=nginx:1.29
kubectl rollout status deployment/nginx-alb-demo
```

### 4. Remove the demo and destroy temporary infrastructure

**On Bastion**, delete the Ingress **before destroying EKS**:

```bash
kubectl delete -f nginx-alb.yaml
```

If this YAML includes other objects, `kubectl delete -f` deletes those
objects too. Confirm in **AWS Console > EC2 > Load Balancers** that the
controller has removed the ALB and associated target groups. A lingering
ALB can continue to incur charges and prevent clean VPC teardown.

`helm uninstall aws-load-balancer-controller -n kube-system` is **optional**
once the ALB is gone: the controller will disappear when EKS is destroyed.
If you choose to uninstall it, do so **after** the ALB has been deleted.

**On platform-tools VM**, from `infra/aws/terragrunt/eks-addons`:

```bash
terragrunt destroy
```

Then from `infra/aws/terragrunt`:

```bash
terragrunt run --all --filter '!./eks-addons' --filter '!./eks-iam' destroy
```

The `eks-iam` module is deliberately persistent. **Do not use unfiltered
`terragrunt run --all destroy`**: its three IAM resources have
`lifecycle.prevent_destroy = true`, so a full-root destroy fails.
Leaving those IAM resources allows the next apply to reuse them.
The permanent VPC in `infra/aws/terraform` is outside this Terragrunt root
and is not destroyed.

Check NAT gateways are `Deleted`, Elastic IPs are released, and there
are no remaining billable ALBs/EC2/EKS resources.

### Troubleshooting

- **ALB not created**: `kubectl describe ingress nginx-alb` and inspect
  the Events. `FailedBuildModel` / `AccessDeniedException` usually points
  to the controller's Pod Identity role trust or permissions.
- **EBS CSI add-on stuck**: inspect the EKS add-on status and the EBS CSI
  Pod Identity role trust; the same Pod Identity assumption issue occurred
  previously in this lab.
- **Helm cannot connect to cluster**: use Bastion, not the local Vagrant VM.
  The Kubernetes API endpoint is private-only.
- **Destroy fails on IAM prevent_destroy**: use the filtered destroy command
  above. Persistent IAM is not an error or a paid AWS service by itself.
- **ALB targets show Draining**: this is expected temporarily after a rolling
  update or Pod replacement; confirm the remaining targets are Healthy.

No DNS hosted zone, DNS record, or application is created by the Terraform
add-on unit; the demo and its Ingress are separate Kubernetes resources.
