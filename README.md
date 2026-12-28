# ctv-infrastructure-api-01

API Gateway única de Chapa Tu Venta (REST, Terraform). Todas las Lambdas se exponen desde aquí.

| Prefijo | Quién la usa | Auth |
| --- | --- | --- |
| `/admin/*` | App de vendedores | Siempre, con `lambda-authorizer-v1` |
| `/store/*` | Tienda pública (`customer-web`) | Sin token, solo `GET` |

## Agregar una ruta

1. Despliega la Lambda desde su repo (`ctv-lambda-<nombre>-<env>-01`).
2. Agrega la ruta en el archivo de su dominio, en [`terraform/openapi/`](terraform/openapi), con `uri: "${uris["<nombre>"]}"`.

El permiso de invocación y la publicación se generan solos. El plan falla si la Lambda no existe, si una ruta `/admin` no lleva `LambdaAuthorizer` o si una `/store` no es `GET`.
