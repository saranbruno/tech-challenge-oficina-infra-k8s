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

output "api_id" {
  description = "ID do HTTP API do ambiente."
  value       = module.api_gateway.api_id
}

output "api_endpoint" {
  description = "URL publica do HTTP API do ambiente."
  value       = module.api_gateway.api_endpoint
}

output "api_execution_arn" {
  description = "ARN de execucao do HTTP API, usado na permissao de invocacao da Function."
  value       = module.api_gateway.execution_arn
}

output "jwt_issuer" {
  description = "Emissor do JWT do cliente: a Function o usa em JWT_ISSUER e a aplicacao em CUSTOMER_JWT_ISSUER."
  value       = module.api_gateway.jwt_issuer
}

output "jwt_audience" {
  description = "Audiencia do JWT do cliente."
  value       = module.api_gateway.jwt_audience
}

output "customer_jwks_url" {
  description = "JWKS publicado pela Function atras do HTTP API, usado em CUSTOMER_JWT_JWKS_URL."
  value       = "${module.api_gateway.api_endpoint}/.well-known/jwks.json"
}

output "application_integration_id" {
  description = "Integracao da aplicacao, alvo da rota protegida do cliente."
  value       = module.api_gateway.application_integration_id
}

output "authentication_function_arn" {
  description = "Function de autenticacao esperada pelas rotas de autenticacao."
  value       = module.api_gateway.authentication_function_arn
}

output "vpc_link_id" {
  description = "VPC Link do HTTP API."
  value       = module.api_gateway.vpc_link_id
}

output "access_log_group_name" {
  description = "Log group dos access logs do HTTP API."
  value       = module.api_gateway.access_log_group_name
}

output "nlb_arn" {
  description = "NLB interno do ambiente."
  value       = module.internal_nlb.load_balancer_arn
}

output "nlb_listener_arn" {
  description = "Listener do NLB usado pela integracao privada."
  value       = module.internal_nlb.listener_arn
}

output "target_group_arn" {
  description = "Target group da aplicacao, usado pelo TargetGroupBinding do namespace do ambiente."
  value       = module.internal_nlb.target_group_arn
}

output "application_runtime_role_arn" {
  description = "Role IRSA da ServiceAccount oficina-api."
  value       = module.application_runtime.runtime_role_arn
}

output "application_secret_name" {
  description = "Segredo com as chaves da aplicacao no ambiente."
  value       = module.application_runtime.secret_name
}

output "application_delivery_principals" {
  description = "Roles de entrega com acesso ao namespace do ambiente."
  value       = module.application_runtime.delivery_access_principals
}
