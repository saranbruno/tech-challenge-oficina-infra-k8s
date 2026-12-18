locals {
  oidc_host = "token.actions.githubusercontent.com"

  subject_prefixes = {
    for key, repository in var.repositories :
    key => "repo:${var.github_owner}@${var.github_owner_id}/${repository.name}@${repository.id}"
  }

  environment_roles = {
    for pair in setproduct(keys(var.repositories), ["homolog", "production"]) :
    "${pair[0]}-${pair[1]}" => {
      repository  = pair[0]
      environment = pair[1]
    }
  }
}

resource "aws_iam_openid_connect_provider" "github" {
  url            = "https://${local.oidc_host}"
  client_id_list = ["sts.amazonaws.com"]
}

data "aws_iam_policy_document" "plan_trust" {
  for_each = var.repositories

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
      values   = ["${local.subject_prefixes[each.key]}:pull_request"]
    }
  }
}

resource "aws_iam_role" "plan" {
  for_each = var.repositories

  name                 = "tc-oficina-${each.key}-plan"
  description          = "Plan somente leitura dos Pull Requests de ${each.value.name}."
  assume_role_policy   = data.aws_iam_policy_document.plan_trust[each.key].json
  max_session_duration = 3600
}

resource "aws_iam_role_policy_attachment" "plan_read_only" {
  for_each = var.repositories

  role       = aws_iam_role.plan[each.key].name
  policy_arn = "arn:aws:iam::aws:policy/ReadOnlyAccess"
}

data "aws_iam_policy_document" "plan_state_lock" {
  for_each = var.repositories

  statement {
    sid       = "ListarState"
    effect    = "Allow"
    actions   = ["s3:ListBucket"]
    resources = [aws_s3_bucket.state.arn]

    condition {
      test     = "StringLike"
      variable = "s3:prefix"
      values   = ["${each.key}/*"]
    }
  }

  statement {
    sid       = "LerState"
    effect    = "Allow"
    actions   = ["s3:GetObject"]
    resources = ["${aws_s3_bucket.state.arn}/${each.key}/*"]
  }

  statement {
    sid       = "GerenciarLock"
    effect    = "Allow"
    actions   = ["s3:PutObject", "s3:DeleteObject"]
    resources = ["${aws_s3_bucket.state.arn}/${each.key}/*.tflock"]
  }
}

resource "aws_iam_role_policy" "plan_state_lock" {
  for_each = var.repositories

  name   = "state-lock"
  role   = aws_iam_role.plan[each.key].id
  policy = data.aws_iam_policy_document.plan_state_lock[each.key].json
}

data "aws_iam_policy_document" "environment_trust" {
  for_each = local.environment_roles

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
      values   = ["${local.subject_prefixes[each.value.repository]}:environment:${each.value.environment}"]
    }
  }
}

resource "aws_iam_role" "environment" {
  for_each = local.environment_roles

  name                 = "tc-oficina-${each.key}"
  description          = "Apply do ambiente ${each.value.environment} a partir de ${var.repositories[each.value.repository].name}."
  assume_role_policy   = data.aws_iam_policy_document.environment_trust[each.key].json
  max_session_duration = 3600
}

resource "aws_iam_role_policy_attachment" "environment_admin" {
  for_each = local.environment_roles

  role       = aws_iam_role.environment[each.key].name
  policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess"
}
