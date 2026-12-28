output "api_base_url" {
  description = "URL base; la app agrega /admin y la web /store"
  value       = aws_api_gateway_stage.this.invoke_url
}

output "api_id" {
  description = "ID de la API"
  value       = aws_api_gateway_rest_api.this.id
}

output "certificate_validation_records" {
  description = "CNAME de validación del certificado, para crear en Namecheap"
  value = flatten([
    for cert in aws_acm_certificate.api : [
      for o in cert.domain_validation_options : {
        type  = o.resource_record_type
        name  = o.resource_record_name
        value = o.resource_record_value
      }
    ]
  ])
}

output "domain_record" {
  description = "CNAME del dominio de la API, para crear en Namecheap"
  value = [
    for d in aws_api_gateway_domain_name.api : {
      type  = "CNAME"
      name  = d.domain_name
      value = d.regional_domain_name
    }
  ]
}
