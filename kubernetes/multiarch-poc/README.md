# EKS multi-architecture scheduling POC

The optional `infra/aws/terragrunt/eks-arm-node-group` unit adds one t4g.medium ARM64 managed node to the existing AMD64 EKS cluster. It owns its own IAM role and S3 state; it does not modify the AMD64 node group.

**Important:** This optional unit is under the Terragrunt root, so `terragrunt run --all apply` also includes it. For the normal AMD64-only lab, exclude the ARM unit explicitly using your installed Terragrunt version's exclude flag, or operate on the baseline units individually. Do not run an unfiltered all-unit apply/destroy if you intend to exclude this POC.

From `infra/aws/terragrunt/eks-arm-node-group` after the baseline cluster is active:

```bash
terragrunt run -- plan
terragrunt run -- apply
```

From the repository root:

```bash
kubectl get nodes -L kubernetes.io/arch
kubectl get nodes -o custom-columns='NAME:.metadata.name,TAINTS:.spec.taints'
kubectl apply -f kubernetes/multiarch-poc/nginx-amd64.yaml -f kubernetes/multiarch-poc/nginx-multiarch.yaml
kubectl get pods -o wide
```

The AMD64 Deployment is explicitly pinned to AMD64. The multi-arch Deployment tolerates the ARM taint and prefers ARM, but affinity is a preference rather than a guarantee. Check actual placement before the demo.

To demonstrate fallback, cordon the ARM node and restart the multi-arch Deployment:

```bash
kubectl cordon $(kubectl get nodes -l kubernetes.io/arch=arm64 -o jsonpath='{.items[0].metadata.name}')
kubectl rollout restart deployment/nginx-multiarch
kubectl rollout status deployment/nginx-multiarch
kubectl get pods -o wide
```

Cordon does not evict running Pods; the rollout creates a replacement. The replacement should schedule on AMD64 if sufficient capacity is available. To undo the cordon, uncordon the ARM node.

Cleanup workloads first:

```bash
kubectl delete -f kubernetes/multiarch-poc/nginx-amd64.yaml -f kubernetes/multiarch-poc/nginx-multiarch.yaml
```

Then from `infra/aws/terragrunt/eks-arm-node-group`:

```bash
terragrunt run -- destroy
```

Do not destroy the baseline EKS or AMD64 units. No Terraform commands or AWS changes were executed when preparing this POC.
