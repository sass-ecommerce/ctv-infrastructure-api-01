# CLAUDE.md

API Gateway REST única (`ctv-api-<env>`). Las Lambdas viven en los repos `lambda-*-v1`; aquí solo están las rutas.

- `terraform/openapi/base.yaml`: authorizer, errores del gateway y schema `Error`.
- `terraform/openapi/{admin,store}/<dominio>.yaml`: contrato de cada dominio (rutas, parámetros, cuerpos). `${uris["<función>"]}` es la Lambda `ctv-lambda-<función>-<env>-01`. Es lo único que se toca para agregar o quitar una ruta.
- `terraform/api-gateway.tf`: une los YAML y crea la API, los permisos por ruta, el deployment, el stage y los límites de tráfico.
- `terraform/domain.tf`: certificado, dominio propio y base path `v1` (`api-dev.chapatuventa.shop` en dev, `api.chapatuventa.shop` en prod). El DNS está en Namecheap y sus registros se crean a mano.
- `terraform/tests/`: comprueba sin AWS la auth por prefijo y que no haya rutas, schemas ni `$ref` repetidos o rotos.

## Reglas

- `/admin` siempre con `LambdaAuthorizer`; `/store` sin auth y solo `GET`. No hay otros prefijos.
- Los nombres de schema son únicos en toda la API; los de `/store` empiezan con `Store`.
- Los datos de `/store` son públicos: su Lambda lee tablas `-read` y devuelve una lista fija de campos. `/admin` toma la tienda del token, nunca de la petición.
- El body lo valida cada Lambda. Errores del gateway con el formato `{ code, message, errors }`.
- Orden de despliegue: primero la Lambda, después su ruta.
- `develop` → dev, `staging` → staging, `main` → prod. El PR muestra el plan; el merge aplica. State: `apigateway/<env>/terraform.tfstate`.
- No ejecutar `init`, `plan` ni `apply` contra el backend real en local. En una copia sin backend: `terraform validate` y `terraform test`.
