environment = "prd"

allowed_origins = [
  "https://login.cezzis.com",
  "https://www.cezzis.com",
  "https://cezzis.com"
]

cezzis_platform_onprem_service_principal_object_id = "c073fb3b-6327-4e14-b514-2371b0aff26c"

include_apex_domain_records = true

# Zitadel on login.cezzis.com. Domain and validation record first, then the CNAME cutover flag later.
include_login_frontdoor_domain = false
login_dns_points_to_frontdoor  = false

auth0_custom_domain_cname = "cezzis-cd-skhnnuczfndoqumy.edge.tenants.us.auth0.com"
login_subdomain           = "login"
antiforgery_token_issuer  = "https://www.cezzis.com"
antiforgery_token_header  = "X-AF-Token"