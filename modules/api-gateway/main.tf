locals {
  client_routes = var.customer_jwt_authorizer_enabled ? {
    client = { route_key = "ANY /api/client/{proxy+}", authorized = true }
  } : {}

  application_routes = merge(local.client_routes, {
    admin    = { route_key = "ANY /api/admin/{proxy+}", authorized = false }
    login    = { route_key = "POST /api/admin/auth/login", authorized = false }
    webhooks = { route_key = "ANY /api/webhooks/{proxy+}", authorized = false }
    docs     = { route_key = "GET /docs", authorized = false }
    openapi  = { route_key = "GET /docs/openapi.yaml", authorized = false }
    health   = { route_key = "GET /up", authorized = false }
  })

  authentication_route_keys = [local.application_routes.login.route_key]

  access_log_format = {
    requestId          = "$context.requestId"
    requestTime        = "$context.requestTime"
    ip                 = "$context.identity.sourceIp"
    httpMethod         = "$context.httpMethod"
    routeKey           = "$context.routeKey"
    path               = "$context.path"
    protocol           = "$context.protocol"
    status             = "$context.status"
    responseLength     = "$context.responseLength"
    responseLatency    = "$context.responseLatency"
    integrationStatus  = "$context.integrationStatus"
    integrationLatency = "$context.integrationLatency"
    integrationError   = "$context.integrationErrorMessage"
    authorizerError    = "$context.authorizer.error"
  }
}

resource "aws_security_group" "vpc_link" {
  name        = "${var.name}-vpc-link"
  description = "Interfaces do VPC Link do HTTP API: saida somente para o NLB interno do ambiente."
  vpc_id      = var.vpc_id

  tags = {
    Name = "${var.name}-vpc-link"
  }
}

resource "aws_vpc_security_group_egress_rule" "vpc_link_to_nlb" {
  security_group_id            = aws_security_group.vpc_link.id
  description                  = "Listener do NLB interno."
  ip_protocol                  = "tcp"
  from_port                    = var.nlb_listener_port
  to_port                      = var.nlb_listener_port
  referenced_security_group_id = var.nlb_security_group_id
}

resource "aws_apigatewayv2_vpc_link" "this" {
  name               = var.name
  subnet_ids         = var.subnet_ids
  security_group_ids = [aws_security_group.vpc_link.id]
}

resource "aws_apigatewayv2_api" "this" {
  name          = var.name
  description   = "HTTP API da oficina, ambiente ${var.environment}."
  protocol_type = "HTTP"
}

resource "aws_apigatewayv2_authorizer" "customer_jwt" {
  count = var.customer_jwt_authorizer_enabled ? 1 : 0

  api_id           = aws_apigatewayv2_api.this.id
  name             = "customer-jwt"
  authorizer_type  = "JWT"
  identity_sources = ["$request.header.Authorization"]

  jwt_configuration {
    issuer   = aws_apigatewayv2_api.this.api_endpoint
    audience = [var.jwt_audience]
  }
}

resource "aws_apigatewayv2_integration" "application" {
  api_id                 = aws_apigatewayv2_api.this.id
  description            = "Aplicacao no EKS pelo NLB interno."
  integration_type       = "HTTP_PROXY"
  integration_method     = "ANY"
  integration_uri        = var.nlb_listener_arn
  connection_type        = "VPC_LINK"
  connection_id          = aws_apigatewayv2_vpc_link.this.id
  payload_format_version = "1.0"
  timeout_milliseconds   = 29000
}

resource "aws_apigatewayv2_route" "application" {
  for_each = local.application_routes

  api_id             = aws_apigatewayv2_api.this.id
  route_key          = each.value.route_key
  target             = "integrations/${aws_apigatewayv2_integration.application.id}"
  authorization_type = each.value.authorized ? "JWT" : "NONE"
  authorizer_id      = each.value.authorized ? aws_apigatewayv2_authorizer.customer_jwt[0].id : null
}

resource "aws_cloudwatch_log_group" "access" {
  name              = "/aws/apigateway/${var.name}"
  retention_in_days = var.access_log_retention_days
}

resource "aws_apigatewayv2_stage" "default" {
  api_id      = aws_apigatewayv2_api.this.id
  name        = "$default"
  auto_deploy = true

  default_route_settings {
    throttling_burst_limit = var.throttling_burst_limit
    throttling_rate_limit  = var.throttling_rate_limit
  }

  dynamic "route_settings" {
    for_each = toset(local.authentication_route_keys)

    content {
      route_key              = route_settings.value
      throttling_burst_limit = var.authentication_throttling_burst_limit
      throttling_rate_limit  = var.authentication_throttling_rate_limit
    }
  }

  access_log_settings {
    destination_arn = aws_cloudwatch_log_group.access.arn
    format          = jsonencode(local.access_log_format)
  }

  depends_on = [aws_apigatewayv2_route.application]
}
