locals {
  api_name = "${local.project}-api-${local.stage}"

  # Un archivo por dominio. En cada ruta, uris["<función>"] es su Lambda.
  domain_files = fileset("${path.module}/openapi", "{admin,store}/*.yaml")

  functions = toset(flatten([
    for f in local.domain_files : flatten(regexall("uris\\[\"([a-z0-9-]+)\"\\]", file("${path.module}/openapi/${f}")))
  ]))

  # Rutas con el nombre de su función en lugar del ARN: de aquí salen los permisos.
  route_docs = [
    for f in local.domain_files :
    yamldecode(templatefile("${path.module}/openapi/${f}", { uris = { for fn in local.functions : fn => fn } }))
  ]

  route_list = merge(flatten([
    for doc in local.route_docs : [
      for path, item in doc.paths : {
        for method, op in item : "${upper(method)} ${path}" => {
          method   = upper(method)
          path     = path
          function = op["x-amazon-apigateway-integration"].uri
          secured  = can(op.security[0].LambdaAuthorizer)
        } if method != "parameters"
      }
    ]
  ])...)

  base = yamldecode(templatefile("${path.module}/openapi/base.yaml", {
    api_name              = local.api_name
    authorizer_invoke_uri = "arn:aws:apigateway:${var.aws_region}:lambda:path/2015-03-31/functions/${data.aws_ssm_parameter.authorizer_arn.value}/invocations"
  }))

  domains = [
    for f in local.domain_files :
    yamldecode(templatefile("${path.module}/openapi/${f}", {
      uris = { for fn in local.functions : fn => data.aws_lambda_function.route[fn].invoke_arn }
    }))
  ]

  api_body = jsonencode(merge(local.base, {
    paths = merge(local.domains[*].paths...)
    components = merge(local.base.components, {
      schemas = merge(local.base.components.schemas, local.domains[*].components.schemas...)
    })
  }))
}

resource "aws_api_gateway_rest_api" "this" {
  name        = local.api_name
  description = "API única: /admin para la app (con token) y /store para la tienda pública"
  body        = local.api_body

  tags = local.tags

  lifecycle {
    # La auth depende del prefijo: olvidarla en una ruta hace fallar el plan.
    precondition {
      condition = alltrue([
        for r in local.route_list :
        startswith(r.path, "/admin/") ? r.secured : startswith(r.path, "/store/") && r.method == "GET" && !r.secured
      ])
      error_message = "Las rutas /admin/ llevan LambdaAuthorizer; las /store/ son solo GET y sin auth. No hay otros prefijos."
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
