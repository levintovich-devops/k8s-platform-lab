# Kubernetes Platform Lab

Hands-on platform engineering project covering reproducible local Kubernetes and AWS infrastructure using Terraform and Terragrunt.

## Project tracks

| Track | Status | Documentation |
|---|---|---|
| Local Kubernetes | Implemented | [Calico and Cilium lab](docs/local-kubernetes.md) |
| AWS infrastructure | Implemented | [AWS setup and Terraform](infra/aws/README.md) |
| Private Amazon EKS | Implemented | [Terragrunt deployment](infra/aws/terragrunt/README.md) |
| EKS controllers and storage | Validated | [EKS add-ons and Helm](infra/aws/terragrunt/eks-addons/README.md) |
| NAT-free EKS | Experimental | [VPC endpoints branch](https://github.com/levintovich-devops/k8s-platform-lab/tree/feature/eks-vpc-endpoints) |

## Local Kubernetes

- Two Ubuntu VMs provisioned using Vagrant, VirtualBox, Ansible, kubeadm and containerd.
- Select Calico or Cilium at bootstrap.
- Cilium lab: Hubble, NetworkPolicy, MetalLB and Ingress NGINX.
- Validated application access, cross-node VXLAN traffic and diagnosis of HTTP 504 caused by a denied network policy.

## AWS infrastructure

- Terraform-managed Kubernetes and Tools VPCs, public/private subnets, route tables and Internet Gateways.
- Terragrunt-managed NAT Gateways, SSM bastion, private EKS API, x86/ARM64 managed node groups and EKS add-ons.
- Separate S3 remote states for permanent and temporary infrastructure.
- IAM Identity Center authentication, EKS Pod Identity, AWS Load Balancer Controller and External Secrets Operator.
- Validated ALB application access, Route 53 private DNS, encrypted EBS persistent storage and Secrets Manager integration.

The separate VPC endpoints experiment validated worker registration without NAT after correcting endpoint security-group access and restarting node initialization. Automated endpoint provisioning and a clean end-to-end NAT-free deployment remain unfinished.

## Application and validation

The [Shopping List application](apps/shopping-list/) uses NGINX, Go and PostgreSQL.

- [Application deployment and API testing](kubernetes/shopping-list/README.md)
- [EKS storage and application validation](docs/aws-eks-validation.md)
- [Multi-architecture workload POC](kubernetes/multiarch-poc/README.md)
- [EKS node creation troubleshooting](docs/troubleshooting/eks-node-creation-failure.md)
- [VirtualBox troubleshooting](docs/troubleshooting/virtualbox.md)

## Infrastructure lifecycle

The AWS lab separates persistent networking and IAM from temporary compute and cluster resources to reduce idle cloud costs. See the [deployment and cleanup instructions](infra/aws/terragrunt/README.md) before provisioning.
