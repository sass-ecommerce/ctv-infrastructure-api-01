locals {
  api_name = "${local.project}-api-${local.stage}"
}

resource "aws_api_gateway_rest_api" "this" {
  name        = local.api_name
  description = "API única: /admin para la app (con token) y /store para la tienda pública"
  body        = local.api_body

  tags = local.tags

  lifecycle {
    precondition {
      condition = alltrue([
        for r in local.route_list : r.is_admin || (startswith(r.path, "/store/") && r.method == "GET")
      ])
      error_message = "Toda ruta empieza con /admin/ o /store/, y las de /store/ (sin token) solo pueden ser GET."
    }
  }
}

# Cada ruta solo puede invocar su Lambda, con su método y su path.
resource "aws_lambda_permission" "route" {
  for_each = local.route_list

  statement_id  = "ApiUnica-${replace(replace(each.key, "/[{}]/", ""), "/[^A-Za-z0-9-]+/", "-")}"
  action        = "lambda:InvokeFunction"
  function_name = data.aws_lambda_function.route[each.value.function].function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_api_gateway_rest_api.this.execution_arn}/*/${each.value.method}${replace(each.value.path, "/\\{\\w+\\}/", "*")}"
}

resource "aws_lambda_permission" "authorizer" {
  statement_id  = "ApiUnica-authorizer"
  action        = "lambda:InvokeFunction"
  function_name = data.aws_ssm_parameter.authorizer_arn.value
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_api_gateway_rest_api.this.execution_arn}/authorizers/*"
}

resource "aws_api_gateway_deployment" "this" {
  rest_api_id = aws_api_gateway_rest_api.this.id

  # Se publica cuando los permisos ya existen.
  depends_on = [aws_lambda_permission.route, aws_lambda_permission.authorizer]

  triggers = {
    redeployment = sha1(nonsensitive(local.api_body))
  }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_api_gateway_stage" "this" {
  deployment_id = aws_api_gateway_deployment.this.id
  rest_api_id   = aws_api_gateway_rest_api.this.id
  stage_name    = local.stage

  tags = local.tags
}

resource "aws_api_gateway_method_settings" "all" {
  rest_api_id = aws_api_gateway_rest_api.this.id
  stage_name  = aws_api_gateway_stage.this.stage_name
  method_path = "*/*"

  settings {
    metrics_enabled        = true
    throttling_rate_limit  = var.throttling_rate_limit
    throttling_burst_limit = var.throttling_burst_limit
  }
}
