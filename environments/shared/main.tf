data "aws_caller_identity" "current" {}

data "aws_region" "current" {}

data "aws_iam_role" "pipeline" {
  for_each = toset(["plan", "homolog", "production"])

  name = "tc-oficina-infra-k8s-${each.key}"
}

data "aws_iam_role" "database_pipeline" {
  for_each = var.environments

  name = "tc-oficina-infra-db-${each.key}"
}

data "aws_iam_role" "cluster_admin" {
  for_each = toset(var.cluster_admin_role_names)

  name = each.key
}

module "network" {
  source = "../../modules/network"

  name         = var.name
  cluster_name = var.name
  aws_region   = var.aws_region
}

resource "aws_vpc_security_group_ingress_rule" "endpoints_from_cluster" {
  security_group_id            = module.network.vpc_endpoints_security_group_id
  description                  = "HTTPS a partir dos pods e nos do cluster."
  ip_protocol                  = "tcp"
  from_port                    = 443
  to_port                      = 443
  referenced_security_group_id = module.eks.cluster_security_group_id
}

module "eks" {
  source = "../../modules/eks"

  name                     = var.name
  kubernetes_version       = var.kubernetes_version
  control_plane_subnet_ids = module.network.private_subnet_ids
  node_subnet_ids          = module.network.public_subnet_ids

  admin_principal_arns = merge(
    { "pipeline-production" = data.aws_iam_role.pipeline["production"].arn },
    { for name, role in data.aws_iam_role.cluster_admin : "pessoa-${name}" => role.arn },
  )

  viewer_principal_arns = {
    "pipeline-plan"    = data.aws_iam_role.pipeline["plan"].arn
    "pipeline-homolog" = data.aws_iam_role.pipeline["homolog"].arn
  }

  namespace_editor_principals = {
    for environment, role in data.aws_iam_role.database_pipeline :
    "pipeline-infra-db-${environment}" => {
      principal_arn = role.arn
      namespaces    = [environment]
    }
  }
}

module "platform_addons" {
  source = "../../modules/platform-addons"

  cluster_name      = module.eks.cluster_name
  aws_region        = var.aws_region
  vpc_id            = module.network.vpc_id
  oidc_provider_arn = module.eks.oidc_provider_arn
  oidc_issuer_url   = module.eks.oidc_issuer_url
  secrets_prefix    = var.name

  depends_on = [module.eks]
}

module "ecr" {
  source = "../../modules/ecr"

  name = var.ecr_repository_name
}

resource "kubernetes_namespace_v1" "environment" {
  for_each = var.environments

  metadata {
    name = each.key

    labels = {
      "app.kubernetes.io/part-of" = "tech-challenge-oficina"
      "oficina/environment"       = each.key
    }
  }

  depends_on = [module.eks]
}

resource "kubernetes_cluster_role_v1" "deployer" {
  metadata {
    name = "oficina-deployer"
  }

  rule {
    api_groups = [""]
    resources  = ["configmaps", "services", "serviceaccounts"]
    verbs      = ["get", "list", "watch", "create", "update", "patch", "delete"]
  }

  rule {
    api_groups = [""]
    resources  = ["pods", "pods/log", "events", "endpoints"]
    verbs      = ["get", "list", "watch"]
  }

  rule {
    api_groups = ["apps"]
    resources  = ["deployments"]
    verbs      = ["get", "list", "watch", "create", "update", "patch", "delete"]
  }

  rule {
    api_groups = ["apps"]
    resources  = ["replicasets"]
    verbs      = ["get", "list", "watch"]
  }

  rule {
    api_groups = ["batch"]
    resources  = ["jobs"]
    verbs      = ["get", "list", "watch", "create", "update", "patch", "delete"]
  }

  rule {
    api_groups = ["autoscaling"]
    resources  = ["horizontalpodautoscalers"]
    verbs      = ["get", "list", "watch", "create", "update", "patch", "delete"]
  }

  rule {
    api_groups = ["external-secrets.io"]
    resources  = ["secretstores", "externalsecrets"]
    verbs      = ["get", "list", "watch", "create", "update", "patch", "delete"]
  }

  rule {
    api_groups = ["elbv2.k8s.aws"]
    resources  = ["targetgroupbindings"]
    verbs      = ["get", "list", "watch", "create", "update", "patch", "delete"]
  }

  depends_on = [module.eks]
}

resource "kubernetes_role_binding_v1" "deployer" {
  for_each = var.environments

  metadata {
    name      = "oficina-deployer"
    namespace = kubernetes_namespace_v1.environment[each.key].metadata[0].name
  }

  role_ref {
    api_group = "rbac.authorization.k8s.io"
    kind      = "ClusterRole"
    name      = kubernetes_cluster_role_v1.deployer.metadata[0].name
  }

  subject {
    api_group = "rbac.authorization.k8s.io"
    kind      = "Group"
    name      = "oficina:${each.key}:deployers"
  }
}
