output "account_id" {
  description = "Conta AWS em que o stack e aplicado."
  value       = data.aws_caller_identity.current.account_id
}

output "region" {
  description = "Regiao AWS em que o stack e aplicado."
  value       = data.aws_region.current.region
}

output "caller_arn" {
  description = "Identidade usada pelo pipeline, comprovando a autenticacao OIDC."
  value       = data.aws_caller_identity.current.arn
}
