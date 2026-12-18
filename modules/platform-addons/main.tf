resource "helm_release" "cluster_autoscaler" {
  name       = "cluster-autoscaler"
  namespace  = local.service_accounts["cluster-autoscaler"].namespace
  repository = "https://kubernetes.github.io/autoscaler"
  chart      = "cluster-autoscaler"
  version    = var.chart_versions["cluster-autoscaler"]
  wait       = true
  timeout    = 600

  values = [yamlencode({
    cloudProvider    = "aws"
    awsRegion        = var.aws_region
    fullnameOverride = "cluster-autoscaler"
    autoDiscovery = {
      clusterName = var.cluster_name
    }
    rbac = {
      serviceAccount = {
        create = true
        name   = local.service_accounts["cluster-autoscaler"].name
        annotations = {
          "eks.amazonaws.com/role-arn" = aws_iam_role.irsa["cluster-autoscaler"].arn
        }
      }
    }
    extraArgs = {
      "balance-similar-node-groups"   = true
      "skip-nodes-with-system-pods"   = false
      "skip-nodes-with-local-storage" = false
      "expander"                      = "least-waste"
      "scale-down-unneeded-time"      = var.scale_down_unneeded_time
      "scale-down-delay-after-add"    = var.scale_down_unneeded_time
    }
  })]

  depends_on = [aws_iam_role_policy.cluster_autoscaler]
}

resource "helm_release" "aws_load_balancer_controller" {
  name       = "aws-load-balancer-controller"
  namespace  = local.service_accounts["aws-load-balancer-controller"].namespace
  repository = "https://aws.github.io/eks-charts"
  chart      = "aws-load-balancer-controller"
  version    = var.chart_versions["aws-load-balancer-controller"]
  wait       = true
  timeout    = 600

  values = [yamlencode({
    clusterName = var.cluster_name
    region      = var.aws_region
    vpcId       = var.vpc_id
    serviceAccount = {
      create = true
      name   = local.service_accounts["aws-load-balancer-controller"].name
      annotations = {
        "eks.amazonaws.com/role-arn" = aws_iam_role.irsa["aws-load-balancer-controller"].arn
      }
    }
  })]

  depends_on = [aws_iam_role_policy.aws_load_balancer_controller]
}

resource "helm_release" "external_secrets" {
  name             = "external-secrets"
  namespace        = local.service_accounts["external-secrets"].namespace
  create_namespace = true
  repository       = "https://charts.external-secrets.io"
  chart            = "external-secrets"
  version          = var.chart_versions["external-secrets"]
  wait             = true
  timeout          = 600

  values = [yamlencode({
    installCRDs = true
    serviceAccount = {
      create = true
      name   = local.service_accounts["external-secrets"].name
      annotations = {
        "eks.amazonaws.com/role-arn" = aws_iam_role.irsa["external-secrets"].arn
      }
    }
  })]

  depends_on = [
    aws_iam_role_policy.external_secrets,
    helm_release.aws_load_balancer_controller,
  ]
}
