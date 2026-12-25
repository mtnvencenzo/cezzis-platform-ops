# ----------------------------------------
# App Logs Topic (sbt-)
# Shared by every app that reports exceptions or account
# auth events (Cocktails API, Accounts API, ...) via the
# Dapr pubsub component. Subscriptions below forward by
# message label to the on-prem queues that CloudSync reads.
# ----------------------------------------
module "servicebus_app_logs_topic" {
  source = "git::ssh://git@github.com/mtnvencenzo/Terraform-Modules.git//modules/servicebus-topic"

  namespace_id        = data.azurerm_servicebus_namespace.servicebus_namespace.id
  name_discriminator  = "app-logs"
  sub                 = var.sub
  region              = var.region
  environment         = var.environment
  domain              = var.domain
  resource_group_name = data.azurerm_resource_group.cocktails_resource_group.name
  location            = data.azurerm_resource_group.cocktails_resource_group.location

  providers = {
    azurerm = azurerm
  }

  tags = local.tags
}

# ----------------------------------------
# App Exceptions On-Prem Queue (sbq-)
# ----------------------------------------
module "servicebus_app_exceptions_onprem_queue" {
  source = "git::ssh://git@github.com/mtnvencenzo/Terraform-Modules.git//modules/servicebus-queue"

  namespace_id        = data.azurerm_servicebus_namespace.servicebus_namespace.id
  name_discriminator  = "app-exceptions-onprem"
  sub                 = var.sub
  region              = var.region
  environment         = var.environment
  domain              = var.domain
  resource_group_name = data.azurerm_resource_group.cocktails_resource_group.name
  location            = data.azurerm_resource_group.cocktails_resource_group.location

  providers = {
    azurerm = azurerm
  }

  tags = local.tags
}

module "servicebus_app_exceptions_onprem_subscription" {
  source = "git::ssh://git@github.com/mtnvencenzo/Terraform-Modules.git//modules/servicebus-subscription"

  topic_id            = module.servicebus_app_logs_topic.id
  forward_to          = module.servicebus_app_exceptions_onprem_queue.name
  name_discriminator  = "app-exceptions-onprem"
  sub                 = var.sub
  region              = var.region
  environment         = var.environment
  domain              = var.domain
  resource_group_name = data.azurerm_resource_group.cocktails_resource_group.name
  location            = data.azurerm_resource_group.cocktails_resource_group.location

  providers = {
    azurerm = azurerm
  }

  tags = local.tags
}

# Only forward messages with correlation filter label "app.exception"
module "servicebus_app_exceptions_onprem_subscription_rule" {
  source = "git::ssh://git@github.com/mtnvencenzo/Terraform-Modules.git//modules/servicebus-subscription-rule-correlation"

  subscription_id          = module.servicebus_app_exceptions_onprem_subscription.id
  correlation_filter_label = "app.exception"

  providers = {
    azurerm = azurerm
  }
}

# Listen-only SAS policy; the on-prem consumer (CloudSync) reads with this key
resource "azurerm_servicebus_queue_authorization_rule" "app_exceptions_onprem_listen" {
  name     = "listen"
  queue_id = module.servicebus_app_exceptions_onprem_queue.id
  listen   = true
  send     = false
  manage   = false
}

# ----------------------------------------
# Account Auth Events On-Prem Queue (sbq-)
# Successful logins and new registrations.
# ----------------------------------------
module "servicebus_account_auth_events_onprem_queue" {
  source = "git::ssh://git@github.com/mtnvencenzo/Terraform-Modules.git//modules/servicebus-queue"

  namespace_id        = data.azurerm_servicebus_namespace.servicebus_namespace.id
  name_discriminator  = "account-auth-events-onprem"
  sub                 = var.sub
  region              = var.region
  environment         = var.environment
  domain              = var.domain
  resource_group_name = data.azurerm_resource_group.cocktails_resource_group.name
  location            = data.azurerm_resource_group.cocktails_resource_group.location

  providers = {
    azurerm = azurerm
  }

  tags = local.tags
}

module "servicebus_account_auth_events_onprem_subscription" {
  source = "git::ssh://git@github.com/mtnvencenzo/Terraform-Modules.git//modules/servicebus-subscription"

  topic_id            = module.servicebus_app_logs_topic.id
  forward_to          = module.servicebus_account_auth_events_onprem_queue.name
  name_discriminator  = "account-auth-events-onprem"
  sub                 = var.sub
  region              = var.region
  environment         = var.environment
  domain              = var.domain
  resource_group_name = data.azurerm_resource_group.cocktails_resource_group.name
  location            = data.azurerm_resource_group.cocktails_resource_group.location

  providers = {
    azurerm = azurerm
  }

  tags = local.tags
}

# Forward messages with correlation filter label "account.login.succeeded" or "account.registered"
module "servicebus_account_auth_events_onprem_subscription_rule_login" {
  source = "git::ssh://git@github.com/mtnvencenzo/Terraform-Modules.git//modules/servicebus-subscription-rule-correlation"

  subscription_id          = module.servicebus_account_auth_events_onprem_subscription.id
  correlation_filter_label = "account.login.succeeded"

  providers = {
    azurerm = azurerm
  }
}

module "servicebus_account_auth_events_onprem_subscription_rule_registered" {
  source = "git::ssh://git@github.com/mtnvencenzo/Terraform-Modules.git//modules/servicebus-subscription-rule-correlation"

  subscription_id          = module.servicebus_account_auth_events_onprem_subscription.id
  correlation_filter_label = "account.registered"

  providers = {
    azurerm = azurerm
  }
}

resource "azurerm_servicebus_queue_authorization_rule" "account_auth_events_onprem_listen" {
  name     = "listen"
  queue_id = module.servicebus_account_auth_events_onprem_queue.id
  listen   = true
  send     = false
  manage   = false
}
