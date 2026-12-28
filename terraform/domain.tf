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
