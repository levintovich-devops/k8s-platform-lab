#!/usr/bin/env bash
set -euo pipefail

# Requires AWS CLI IAM/EKS permissions AND access to the private Kubernetes API.
# Do not store AWS credentials in this script.
REGION="${AWS_REGION:-eu-north-1}"
CLUSTER="${EKS_CLUSTER:-aws-lab-eks}"
ROLE="AmazonEKSLoadBalancerControllerRole"
POLICY="AWSLoadBalancerControllerIAMPolicy"
ACCOUNT="$(aws sts get-caller-identity --query Account --output text)"
VPC_ID="$(aws eks describe-cluster --name "$CLUSTER" --region "$REGION" --query 'cluster.resourcesVpcConfig.vpcId' --output text)"
POLICY_ARN="arn:aws:iam::${ACCOUNT}:policy/${POLICY}"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

printf 'Account=%s Cluster=%s Region=%s VPC=%s\n' "$ACCOUNT" "$CLUSTER" "$REGION" "$VPC_ID"

if ! aws eks describe-addon --cluster-name "$CLUSTER" --addon-name eks-pod-identity-agent --region "$REGION" >/dev/null 2>&1; then
  aws eks create-addon --cluster-name "$CLUSTER" --addon-name eks-pod-identity-agent --region "$REGION"
fi
aws eks wait addon-active --cluster-name "$CLUSTER" --addon-name eks-pod-identity-agent --region "$REGION"

TRUST_FILE="$(mktemp)"
POLICY_FILE="$(mktemp)"
trap 'rm -f "$TRUST_FILE" "$POLICY_FILE"' EXIT
cat > "$TRUST_FILE" <<'JSON'
{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Principal":{"Service":"pods.eks.amazonaws.com"},"Action":["sts:AssumeRole","sts:TagSession"]}]}
JSON

CONTROLLER_VERSION="v2.14.1"
curl -fsSL "https://raw.githubusercontent.com/kubernetes-sigs/aws-load-balancer-controller/${CONTROLLER_VERSION}/docs/install/iam_policy.json" -o "$POLICY_FILE"
python3 - "$POLICY_FILE" <<'PY'
import json, sys
path = sys.argv[1]
with open(path) as f:
    policy = json.load(f)
if not any('ec2:ValidateSecurityGroupQuotasForInterface' in str(stmt.get('Action', [])) for stmt in policy['Statement']):
    policy['Statement'].append({'Effect': 'Allow', 'Action': ['ec2:ValidateSecurityGroupQuotasForInterface'], 'Resource': '*'})
with open(path, 'w') as f:
    json.dump(policy, f)
PY

if ! aws iam get-policy --policy-arn "$POLICY_ARN" >/dev/null 2>&1; then
  aws iam create-policy --policy-name "$POLICY" --policy-document "file://$POLICY_FILE" >/dev/null
fi
if ! aws iam get-role --role-name "$ROLE" >/dev/null 2>&1; then
  aws iam create-role --role-name "$ROLE" --assume-role-policy-document "file://$TRUST_FILE" >/dev/null
fi
aws iam attach-role-policy --role-name "$ROLE" --policy-arn "$POLICY_ARN"

if ! aws eks list-pod-identity-associations --cluster-name "$CLUSTER" --region "$REGION" \
  --query "associations[?namespace=='kube-system' && serviceAccount=='aws-load-balancer-controller'].associationId" --output text | grep -q .; then
  aws eks create-pod-identity-association --cluster-name "$CLUSTER" --region "$REGION" \
    --namespace kube-system --service-account aws-load-balancer-controller \
    --role-arn "arn:aws:iam::${ACCOUNT}:role/${ROLE}" >/dev/null
fi

helm repo add eks https://aws.github.io/eks-charts --force-update
helm repo update eks
helm upgrade --install aws-load-balancer-controller eks/aws-load-balancer-controller \
  -n kube-system --set clusterName="$CLUSTER" --set region="$REGION" --set vpcId="$VPC_ID" \
  --set serviceAccount.create=true --set serviceAccount.name=aws-load-balancer-controller \
  --wait --timeout 5m

kubectl apply -f "$SCRIPT_DIR/nginx-alb.yaml"
kubectl get ingress nginx-alb -n default
