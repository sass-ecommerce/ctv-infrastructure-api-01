# Sin AWS: comprueba la definición que se genera desde routes.tf.
mock_provider "aws" {}

variables {
  aws_region  = "us-east-1"
  environment = "dev"
}

run "definicion" {
  command = plan

  # Los datos simulados salen de aquí para que la definición se conozca en el plan.
  override_data {
    target = data.aws_ssm_parameter.authorizer_arn
    values = { value = "arn:aws:lambda:us-east-1:000000000000:function:authorizer" }
  }

  assert {
    condition = alltrue(flatten([
      for path, methods in jsondecode(nonsensitive(local.api_body)).paths : [
        for m in methods : length(m.security) == 1 && can(m.security[0].LambdaAuthorizer)
      ] if startswith(path, "/admin/")
    ]))
    error_message = "Hay una ruta /admin sin authorizer."
  }

  assert {
    condition = alltrue([
      for path, methods in jsondecode(nonsensitive(local.api_body)).paths :
      keys(methods) == ["get"] && length(methods.get.security) == 0 if startswith(path, "/store/")
    ])
    error_message = "Las rutas /store son solo GET y sin token."
  }

  assert {
    condition = length(local.routes) == sum([
      for methods in jsondecode(nonsensitive(local.api_body)).paths : length(methods)
    ])
    error_message = "La definición no tiene todas las rutas de routes.tf."
  }

  assert {
    condition     = length(distinct([for p in aws_lambda_permission.route : p.statement_id])) == length(local.routes)
    error_message = "Dos rutas generan el mismo statement_id."
  }
}
