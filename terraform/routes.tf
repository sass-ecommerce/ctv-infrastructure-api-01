# Todas las rutas de la API: "MÉTODO /ruta" = Lambda, sin el prefijo
# ctv-lambda- ni el sufijo -<env>-01.
#
# La autenticación sale del prefijo, no se configura por ruta:
#   /admin/*  app de vendedores: SIEMPRE con lambda-authorizer-v1.
#   /store/*  tienda pública (customer-web): sin token y solo GET.
#
# La Lambda tiene que existir antes de agregar su ruta: si no, el plan falla.
locals {
  routes = {
    # lambda-products-v1
    "GET /admin/products"         = "list-products"
    "POST /admin/products"        = "create-product"
    "GET /admin/products/{id}"    = "get-product"
    "PATCH /admin/products/{id}"  = "update-product"
    "DELETE /admin/products/{id}" = "delete-product"

    # lambda-collections-v1
    "GET /admin/collections"                  = "list-collections"
    "POST /admin/collections"                 = "create-collection"
    "DELETE /admin/collections"               = "delete-collections"
    "GET /admin/collections/{id}"             = "get-collection"
    "PATCH /admin/collections/{id}"           = "update-collection"
    "GET /admin/collections/{id}/products"    = "list-collection-products"
    "POST /admin/collections/{id}/products"   = "add-collection-products"
    "DELETE /admin/collections/{id}/products" = "remove-collection-products"

    # lambda-categories-v1
    "GET /admin/categories"         = "list-categories"
    "POST /admin/categories"        = "create-category"
    "GET /admin/categories/{id}"    = "get-category"
    "PATCH /admin/categories/{id}"  = "update-category"
    "DELETE /admin/categories/{id}" = "delete-category"

    # lambda-tenants-v1
    "POST /admin/tenants"           = "create-tenant"
    "GET /admin/tenants/me"         = "get-my-tenant"
    "PATCH /admin/tenants/me"       = "update-my-tenant"
    "GET /admin/tenants/onboarding" = "get-onboarding"

    # lambda-users-v1
    "GET /admin/users/me"    = "get-me"
    "PATCH /admin/users/me"  = "update-me"
    "DELETE /admin/users/me" = "delete-me"

    # lambda-storage-v1
    "POST /admin/storage/presigned-upload" = "http-storage"

    # lambda-users-products-v1 (lecturas públicas)
    "GET /store/products"          = "get-dynamodb-products"
    "GET /store/products/{id}"     = "get-dynamodb-products"
    "GET /store/collections"       = "get-dynamodb-collections"
    "GET /store/collections/{id}"  = "get-dynamodb-collections"
    "GET /store/categories"        = "get-dynamodb-categories"
    "GET /store/tenants/by-domain" = "get-dynamodb-tenant-by-domain"
  }
}
