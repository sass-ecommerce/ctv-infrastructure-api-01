output "api_base_url" {
  description = "URL base; la app agrega /admin y la web /store"
  value       = aws_api_gateway_stage.this.invoke_url
}

output "api_id" {
  description = "ID de la API"
  value       = aws_api_gateway_rest_api.this.id
}
