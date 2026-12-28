# Publicado por lambda-authorizer-v1.
data "aws_ssm_parameter" "authorizer_arn" {
  name = "/${local.stage}/${local.project}/lambda/authorizer-arn"
}

# Las Lambdas las crea cada repo; aquí solo se leen por nombre.
data "aws_lambda_function" "route" {
  for_each = toset(values(local.routes))

  function_name = "${local.project}-lambda-${each.key}-${local.stage}-01"
}
