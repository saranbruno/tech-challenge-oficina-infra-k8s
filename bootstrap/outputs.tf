output "state_bucket" {
  description = "Bucket do state remoto, usado como TF_STATE_BUCKET nos repositorios."
  value       = aws_s3_bucket.state.bucket
}

output "github_oidc_provider_arn" {
  description = "ARN do provedor OIDC do GitHub Actions."
  value       = aws_iam_openid_connect_provider.github.arn
}

output "plan_role_arns" {
  description = "Roles de plan dos Pull Requests, por repositorio."
  value       = { for key, role in aws_iam_role.plan : key => role.arn }
}

output "environment_role_arns" {
  description = "Roles de apply por repositorio e ambiente."
  value       = { for key, role in aws_iam_role.environment : key => role.arn }
}

output "budget_name" {
  description = "Nome do AWS Budget mensal."
  value       = aws_budgets_budget.monthly.name
}

output "application_role_arns" {
  description = "Roles de entrega continua da aplicacao por ambiente."
  value       = { for environment, role in aws_iam_role.application : environment => role.arn }
}
