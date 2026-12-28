# CLAUDE.md

API Gateway REST única (`ctv-api-<env>`). Las Lambdas viven en los repos `lambda-*-v1`; aquí solo están las rutas.

- `terraform/routes.tf`: tabla `"MÉTODO /ruta" = "<lambda>"`. Es lo único que se toca para agregar o quitar una ruta.
- `terraform/openapi.tf`: genera la definición OpenAPI. La auth depende del prefijo: `/admin/` lleva authorizer, `/store/` no y solo admite `GET`.
- `terraform/main.tf`: API, permisos por ruta, deployment, stage y límites de tráfico.
- `terraform/tests/`: comprueba la auth de las rutas sin usar AWS.

## Reglas

- Los datos de `/store` son públicos: su Lambda lee tablas `-read` y devuelve una lista fija de campos. `/admin` toma la tienda del token, nunca de la petición.
- El body lo valida cada Lambda. Errores del gateway con el formato `{ code, message, errors }`.
- Orden de despliegue: primero la Lambda, después su ruta.
- `develop` → dev, `staging` → staging, `main` → prod. El PR muestra el plan; el merge aplica. State: `apigateway/<env>/terraform.tfstate`.
- No ejecutar `init`, `plan` ni `apply` contra el backend real en local. En una copia sin backend: `terraform validate` y `terraform test`.
