output "api_id" {
  description = "ID do HTTP API."
  value       = aws_apigatewayv2_api.this.id
}

output "api_endpoint" {
  description = "URL publica do HTTP API, tambem usada como emissor do JWT do cliente."
  value       = aws_apigatewayv2_api.this.api_endpoint
}

output "execution_arn" {
  description = "ARN de execucao do HTTP API, usado na permissao de invocacao da Function."
  value       = aws_apigatewayv2_api.this.execution_arn
}

output "authorizer_id" {
  description = "JWT Authorizer das rotas do cliente, nulo enquanto desligado."
  value       = one(aws_apigatewayv2_authorizer.customer_jwt[*].id)
}

output "jwt_issuer" {
  description = "Emissor exigido pelo JWT Authorizer."
  value       = aws_apigatewayv2_api.this.api_endpoint
}

output "jwt_audience" {
  description = "Audiencia exigida pelo JWT Authorizer."
  value       = var.jwt_audience
}

output "vpc_link_id" {
  description = "VPC Link do HTTP API."
  value       = aws_apigatewayv2_vpc_link.this.id
}

output "vpc_link_security_group_id" {
  description = "Security Group das interfaces do VPC Link."
  value       = aws_security_group.vpc_link.id
}

output "access_log_group_name" {
  description = "Log group dos access logs do stage."
  value       = aws_cloudwatch_log_group.access.name
}
