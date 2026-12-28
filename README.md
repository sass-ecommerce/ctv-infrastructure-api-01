# ctv-infraestructure-apigateway-01

API Gateway única de Chapa Tu Venta (REST, Terraform). Todas las Lambdas se exponen desde aquí.

| Prefijo | Quién la usa | Auth |
| --- | --- | --- |
| `/admin/*` | App de vendedores | Siempre, con `lambda-authorizer-v1` |
| `/store/*` | Tienda pública (`customer-web`) | Sin token, solo `GET` |

## Agregar una ruta

1. Despliega la Lambda desde su repo (`ctv-lambda-<nombre>-<env>-01`).
2. Agrega una línea en [`terraform/routes.tf`](terraform/routes.tf):

   ```hcl
   "GET /admin/orders" = "list-orders"
   ```

La auth, el permiso de invocación y la publicación salen de esa línea. Si la Lambda no existe, el plan falla.
