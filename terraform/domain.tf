# Dominio propio de la API. El DNS de chapatuventa.shop está en Namecheap, así
# que los registros se crean a mano con los valores de los outputs.
locals {
  api_domain = lookup({
    dev  = "api-dev.chapatuventa.shop"
    prod = "api.chapatuventa.shop"
  }, local.stage, null)
}

# Se renueva solo mientras exista su CNAME de validación.
resource "aws_acm_certificate" "api" {
  count = local.api_domain == null ? 0 : 1

  domain_name       = local.api_domain
  validation_method = "DNS"

  tags = local.tags

  lifecycle {
    create_before_destroy = true
  }
}

# Espera a que el certificado esté validado: AWS no crea el dominio sin eso. En
# un ambiente nuevo hay que crear el CNAME de validación mientras espera.
resource "aws_acm_certificate_validation" "api" {
  count = length(aws_acm_certificate.api)

  certificate_arn = aws_acm_certificate.api[0].arn

  timeouts {
    create = "30m"
  }
}

resource "aws_api_gateway_domain_name" "api" {
  count = length(aws_acm_certificate.api)

  domain_name              = local.api_domain
  regional_certificate_arn = aws_acm_certificate_validation.api[0].certificate_arn
  security_policy          = "TLS_1_2"

  endpoint_configuration {
    types = ["REGIONAL"]
  }

  tags = local.tags
}

# https://<dominio>/v1/admin/... y https://<dominio>/v1/store/...
resource "aws_api_gateway_base_path_mapping" "v1" {
  count = length(aws_acm_certificate.api)

  api_id      = aws_api_gateway_rest_api.this.id
  stage_name  = aws_api_gateway_stage.this.stage_name
  domain_name = aws_api_gateway_domain_name.api[0].domain_name
  base_path   = "v1"
}
