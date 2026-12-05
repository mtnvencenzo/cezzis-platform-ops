variable "domain" {
  type        = string
  description = "Domain name. Use only lowercase letters and numbers"
  default     = "cocktails"
}

variable "owner" {
  type    = string
  default = "cocktails.shared"
}

variable "product" {
  type    = string
  default = "cezzis"
}

variable "shortdomain" {
  type        = string
  description = "Short domain name. Use only lowercase letters and numbers"
  default     = "cockti"
}

variable "environment" {
  type        = string
  description = "Environment name, e.g. 'dev' or 'stg' or 'prd'"
}

variable "region" {
  type    = string
  default = "eus"
}

variable "sub" {
  type        = string
  description = "Subscription short identitifer to be used in resource naming"
  default     = "vec"
}

variable "sequence" {
  type        = string
  description = "The sequence number of the resource typically starting with 001"
  default     = "001"
}

variable "short_sequence" {
  type        = string
  description = "The short sequence number of the resource typically starting with 1"
  default     = "1"
}

variable "global_environment" {
  type        = string
  description = "The global environment name"
  default     = "glo"
}

variable "allowed_origins" {
  type    = list(string)
  default = []
}

variable "cezzis_platform_onprem_service_principal_object_id" {
  type        = string
  description = "The object ID of the Cezzis Platform On-Premises service principal"
}

variable "include_apex_domain_records" {
  type    = bool
  default = false
}

variable "include_login_frontdoor_domain" {
  type        = bool
  description = "When true, create the login.cezzis.com Front Door custom domain and its DNS validation record so Zitadel can be served on it. The login CNAME is unchanged."
  default     = false
}

variable "login_dns_points_to_frontdoor" {
  type        = bool
  description = "When true, the login CNAME points at Front Door (Zitadel) instead of the Auth0 custom domain. This is the Auth0 cutover switch."
  default     = false
}

variable "auth0_custom_domain_cname" {
  type        = string
  description = "Auth0 custom domain (e.g., ...auth0.com)"
}

variable "login_subdomain" {
  type        = string
  description = "Subdomain of cezzis.com that serves login (e.g., login)"
}

variable "antiforgery_token_issuer" {
  type        = string
  description = "The issuer value to be used in antiforgery tokens"
}

variable "antiforgery_token_header" {
  type        = string
  description = "The header name to be used in antiforgery tokens"
}