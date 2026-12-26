output "runtime_role_arn" {
  description = "Role IRSA anotada na ServiceAccount da aplicacao."
  value       = aws_iam_role.runtime.arn
}

output "secret_name" {
  description = "Segredo com as chaves da aplicacao."
  value       = aws_secretsmanager_secret.application.name
}

output "delivery_access_principals" {
  description = "Roles de entrega com acesso ao namespace do ambiente."
  value       = sort([for entry in aws_eks_access_entry.delivery : entry.principal_arn])
}
