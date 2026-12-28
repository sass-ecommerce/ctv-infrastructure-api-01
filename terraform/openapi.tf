# Arma la definición OpenAPI de la API a partir de la tabla de routes.tf.
locals {
  route_list = {
    for route, function in local.routes : route => {
      method   = split(" ", route)[0]
      path     = split(" ", route)[1]
      function = function
      is_admin = startswith(split(" ", route)[1], "/admin/")
    }
  }

  # Mismo formato de error que las Lambdas: { code, message, errors }.
  gateway_responses = {
    for type, response in {
      UNAUTHORIZED  = { status = 401, message = "Invalid or expired token" }
      ACCESS_DENIED = { status = 403, message = "Forbidden" }
      # En una API REST, una ruta inexistente responde 403 "Missing Authentication Token".
      MISSING_AUTHENTICATION_TOKEN = { status = 404, message = "Resource not found" }
      RESOURCE_NOT_FOUND           = { status = 404, message = "Resource not found" }
      THROTTLED                    = { status = 429, message = "Too many requests" }
      } : type => {
      statusCode = response.status
      responseTemplates = {
        "application/json" = jsonencode({ code = response.status, message = response.message, errors = null })
      }
    }
  }

  api_body = jsonencode({
    openapi = "3.0.1"
    info    = { title = local.api_name, version = "1.0" }

    "x-amazon-apigateway-gateway-responses" = merge(local.gateway_responses, {
      DEFAULT_5XX = {
        responseTemplates = {
          "application/json" = jsonencode({ code = 500, message = "Internal server error", errors = null })
        }
      }
    })

    paths = {
      for path in distinct([for r in local.route_list : r.path]) : path => {
        for r in local.route_list : lower(r.method) => {
          security = r.is_admin ? [{ LambdaAuthorizer = [] }] : []
          parameters = [
            for name in flatten(regexall("\\{(\\w+)\\}", r.path)) :
            { name = name, in = "path", required = true, schema = { type = "string" } }
          ]
          responses = { "200" = { description = "OK" } }
          "x-amazon-apigateway-integration" = {
            type = "aws_proxy"
            # Las integraciones Lambda proxy siempre invocan con POST.
            httpMethod          = "POST"
            uri                 = data.aws_lambda_function.route[r.function].invoke_arn
            passthroughBehavior = "when_no_match"
          }
        } if r.path == path
      }
    }

    components = {
      securitySchemes = {
        LambdaAuthorizer = {
          type                           = "apiKey"
          name                           = "Authorization"
          in                             = "header"
          "x-amazon-apigateway-authtype" = "custom"
          "x-amazon-apigateway-authorizer" = {
            type                         = "token"
            authorizerUri                = "arn:aws:apigateway:${var.aws_region}:lambda:path/2015-03-31/functions/${data.aws_ssm_parameter.authorizer_arn.value}/invocations"
            identitySource               = "method.request.header.Authorization"
            authorizerResultTtlInSeconds = 300
          }
        }
      }
    }
  })
}
