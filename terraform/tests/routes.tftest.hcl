# Sin AWS: la definición que se arma con los YAML de openapi/.
mock_provider "aws" {}

variables {
  aws_region  = "us-east-1"
  environment = "dev"
}

run "definicion" {
  command = plan

  override_data {
    target = data.aws_ssm_parameter.authorizer_arn
    values = { value = "arn:aws:lambda:us-east-1:000000000000:function:authorizer" }
  }

  assert {
    condition = alltrue(flatten([
      for path, item in jsondecode(nonsensitive(local.api_body)).paths : [
        for method, op in item :
        startswith(path, "/admin/") ? can(op.security[0].LambdaAuthorizer) : !can(op.security[0]) if method != "parameters"
      ]
    ]))
    error_message = "La auth de alguna ruta no corresponde a su prefijo."
  }

  # Dos archivos con la misma ruta o el mismo schema se pisarían en silencio.
  assert {
    condition     = length(jsondecode(nonsensitive(local.api_body)).paths) == sum([for d in local.route_docs : length(d.paths)])
    error_message = "Una ruta está repetida en dos archivos."
  }

  assert {
    condition = length(jsondecode(nonsensitive(local.api_body)).components.schemas) == (
      length(local.base.components.schemas) + sum([for d in local.route_docs : length(d.components.schemas)])
    )
    error_message = "Un schema está repetido en dos archivos."
  }

  assert {
    condition = alltrue([
      for ref in flatten(regexall("#/components/schemas/(\\w+)", nonsensitive(local.api_body))) :
      contains(keys(jsondecode(nonsensitive(local.api_body)).components.schemas), ref)
    ])
    error_message = "Hay un $ref a un schema que no existe."
  }

  assert {
    condition     = length(distinct([for p in aws_lambda_permission.route : p.statement_id])) == length(local.route_list)
    error_message = "Dos rutas generan el mismo statement_id."
  }
}
