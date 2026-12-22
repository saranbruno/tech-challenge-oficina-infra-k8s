data "aws_caller_identity" "current" {}

data "aws_partition" "current" {}

data "aws_region" "current" {}

locals {
  oidc_host           = replace(var.oidc_issuer_url, "https://", "")
  secret_arn_prefix   = "arn:${data.aws_partition.current.partition}:secretsmanager:${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}:secret:${var.secrets_prefix}/${var.environment}"
  application_secrets = ["${local.secret_arn_prefix}/app-*", "${local.secret_arn_prefix}/database/app-*"]
}

ephemeral "random_password" "app_key" {
  length  = 32
  special = false
}

ephemeral "random_password" "jwt_secret" {
  length  = 64
  special = false
}

ephemeral "random_password" "webhook_secret" {
  length  = 64
  special = false
}

ephemeral "random_password" "admin_password" {
  length      = 32
  special     = false
  min_lower   = 4
  min_upper   = 4
  min_numeric = 4
}

resource "aws_secretsmanager_secret" "application" {
  name                    = "${var.secrets_prefix}/${var.environment}/app"
  description             = "Chaves da aplicacao no ambiente ${var.environment}."
  recovery_window_in_days = 0
}

resource "aws_secretsmanager_secret_version" "application" {
  secret_id = aws_secretsmanager_secret.application.id
  secret_string_wo = jsonencode({
    APP_KEY                      = "base64:${base64encode(ephemeral.random_password.app_key.result)}"
    JWT_SECRET                   = ephemeral.random_password.jwt_secret.result
    SERVICE_ORDER_WEBHOOK_SECRET = ephemeral.random_password.webhook_secret.result
    ADMIN_PASSWORD               = ephemeral.random_password.admin_password.result
  })
  secret_string_wo_version = var.secret_version
}

data "aws_iam_policy_document" "trust" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [var.oidc_provider_arn]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.oidc_host}:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.oidc_host}:sub"
      values   = ["system:serviceaccount:${var.environment}:${var.service_account_name}"]
    }
  }
}

resource "aws_iam_role" "runtime" {
  name                 = "${var.name}-app-runtime"
  description          = "IRSA da aplicacao no namespace ${var.environment}."
  assume_role_policy   = data.aws_iam_policy_document.trust.json
  max_session_duration = 3600
}

data "aws_iam_policy_document" "runtime" {
  statement {
    sid       = "LerSegredosDoAmbiente"
    effect    = "Allow"
    actions   = ["secretsmanager:DescribeSecret", "secretsmanager:GetSecretValue"]
    resources = local.application_secrets
  }
}

resource "aws_iam_role_policy" "runtime" {
  name   = "segredos"
  role   = aws_iam_role.runtime.id
  policy = data.aws_iam_policy_document.runtime.json
}

data "aws_iam_roles" "delivery" {
  name_regex = "^${var.delivery_role_name}$"
}

resource "aws_eks_access_entry" "delivery" {
  for_each = data.aws_iam_roles.delivery.arns

  cluster_name      = var.cluster_name
  principal_arn     = each.value
  type              = "STANDARD"
  kubernetes_groups = [var.deployer_group]
}
