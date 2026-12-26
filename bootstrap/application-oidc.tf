data "aws_caller_identity" "current" {}

locals {
  application_subject_prefix = "repo:${var.github_owner}@${var.github_owner_id}/${var.application_repository.name}@${var.application_repository.id}"
  application_environments   = toset(["homolog", "production"])
}

data "aws_iam_policy_document" "application_trust" {
  for_each = local.application_environments

  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.oidc_host}:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.oidc_host}:sub"
      values   = ["${local.application_subject_prefix}:environment:${each.key}"]
    }
  }
}

resource "aws_iam_role" "application" {
  for_each = local.application_environments

  name                 = "tc-oficina-app-${each.key}"
  description          = "Entrega continua da aplicacao no ambiente ${each.key} a partir de ${var.application_repository.name}."
  assume_role_policy   = data.aws_iam_policy_document.application_trust[each.key].json
  max_session_duration = 3600
}

data "aws_iam_policy_document" "application_delivery" {
  for_each = local.application_environments

  statement {
    sid       = "AutenticarNoEcr"
    effect    = "Allow"
    actions   = ["ecr:GetAuthorizationToken"]
    resources = ["*"]
  }

  statement {
    sid    = "PublicarImagem"
    effect = "Allow"
    actions = [
      "ecr:BatchCheckLayerAvailability",
      "ecr:BatchGetImage",
      "ecr:CompleteLayerUpload",
      "ecr:DescribeImages",
      "ecr:DescribeImageScanFindings",
      "ecr:GetDownloadUrlForLayer",
      "ecr:InitiateLayerUpload",
      "ecr:PutImage",
      "ecr:UploadLayerPart",
    ]
    resources = ["arn:aws:ecr:${var.aws_region}:${data.aws_caller_identity.current.account_id}:repository/${var.application_ecr_repository_name}"]
  }

  statement {
    sid       = "AcessarCluster"
    effect    = "Allow"
    actions   = ["eks:DescribeCluster"]
    resources = ["arn:aws:eks:${var.aws_region}:${data.aws_caller_identity.current.account_id}:cluster/${var.cluster_name}"]
  }

  statement {
    sid       = "DescobrirBorda"
    effect    = "Allow"
    actions   = ["apigateway:GET"]
    resources = ["arn:aws:apigateway:${var.aws_region}::/apis", "arn:aws:apigateway:${var.aws_region}::/apis/*"]
  }

  statement {
    sid       = "DescobrirTargetGroup"
    effect    = "Allow"
    actions   = ["elasticloadbalancing:DescribeTargetGroups", "elasticloadbalancing:DescribeTargetHealth"]
    resources = ["*"]
  }

  statement {
    sid       = "LerCredencialDoSmoke"
    effect    = "Allow"
    actions   = ["secretsmanager:GetSecretValue"]
    resources = ["arn:aws:secretsmanager:${var.aws_region}:${data.aws_caller_identity.current.account_id}:secret:tc-oficina/${each.key}/app-*"]
  }
}

resource "aws_iam_role_policy" "application_delivery" {
  for_each = local.application_environments

  name   = "delivery"
  role   = aws_iam_role.application[each.key].id
  policy = data.aws_iam_policy_document.application_delivery[each.key].json
}
