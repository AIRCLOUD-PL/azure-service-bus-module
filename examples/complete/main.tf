terraform {
  required_version = ">= 1.5.0"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.0"
    }
  }
}

provider "azurerm" {
  features {}
}

resource "azurerm_resource_group" "example" {
  name     = "rg-servicebus-complete-example"
  location = "West Europe"
}

# Virtual Network for the Service Bus private endpoint
resource "azurerm_virtual_network" "example" {
  name                = "vnet-servicebus-example"
  address_space       = ["10.0.0.0/16"]
  location            = azurerm_resource_group.example.location
  resource_group_name = azurerm_resource_group.example.name
}

resource "azurerm_subnet" "servicebus" {
  name                 = "subnet-servicebus"
  resource_group_name  = azurerm_resource_group.example.name
  virtual_network_name = azurerm_virtual_network.example.name
  address_prefixes     = ["10.0.1.0/24"]

  private_endpoint_network_policies = "Disabled"
}

# Log Analytics Workspace for diagnostics
resource "azurerm_log_analytics_workspace" "example" {
  name                = "log-servicebus-example"
  location            = azurerm_resource_group.example.location
  resource_group_name = azurerm_resource_group.example.name
  sku                 = "PerGB2018"
  retention_in_days   = 30
}

# Complete example with all features
module "example" {
  source = "../.."

  custom_name         = "complete"
  environment         = "example"
  location            = azurerm_resource_group.example.location
  location_short      = "weu"
  resource_group_name = azurerm_resource_group.example.name

  sku                 = "Premium"
  capacity            = 1
  zone_redundant      = true
  minimum_tls_version = "1.2"

  enable_managed_identity = true

  # Namespace-level authorization rules
  namespace_authorization_rules = [
    {
      name   = "sender"
      listen = false
      send   = true
      manage = false
    },
    {
      name   = "listener"
      listen = true
      send   = false
      manage = false
    }
  ]

  # Queues
  queues = [
    {
      name                                 = "orders"
      max_size_in_megabytes                = 2048
      requires_duplicate_detection         = true
      requires_session                     = false
      dead_lettering_on_message_expiration = true
      batched_operations_enabled           = true
      express_enabled                      = false
      partitioning_enabled                 = false
      max_delivery_count                   = 10
      authorization_rules = [
        {
          name   = "orders-sender"
          listen = false
          send   = true
          manage = false
        }
      ]
    }
  ]

  # Topics with subscriptions and a SQL filter rule
  topics = [
    {
      name                         = "events"
      requires_duplicate_detection = true
      authorization_rules = [
        {
          name   = "events-publisher"
          listen = false
          send   = true
          manage = false
        }
      ]
      subscriptions = [
        {
          name                                 = "events-archive"
          max_delivery_count                   = 10
          batched_operations_enabled           = true
          dead_lettering_on_message_expiration = true
          rules = [
            {
              name        = "high-priority-only"
              filter_type = "SqlFilter"
              sql_filter = {
                sql_expression = "Priority = 'High'"
              }
            }
          ]
        }
      ]
    }
  ]

  # Private Endpoint + private DNS zone
  enable_private_endpoint             = true
  private_endpoint_subnet_id          = azurerm_subnet.servicebus.id
  create_private_dns_zone             = true
  private_dns_zone_virtual_network_id = azurerm_virtual_network.example.id

  # Diagnostic Settings
  enable_diagnostic_settings = true
  log_analytics_workspace_id = azurerm_log_analytics_workspace.example.id

  diagnostic_settings = {
    logs = [
      {
        category = "OperationalLogs"
      },
      {
        category = "VNetAndIPFilteringLogs"
      }
    ]
    metrics = [
      {
        category = "AllMetrics"
        enabled  = true
      }
    ]
  }

  # Resource Lock
  enable_resource_lock = true
  lock_level           = "CanNotDelete"

  # Azure Policy
  enable_policy_assignments = true

  tags = {
    Environment = "Example"
    Project     = "Service Bus Module"
    Owner       = "Platform Team"
  }
}

output "servicebus_namespace_id" {
  description = "ID of the Service Bus namespace"
  value       = module.example.servicebus_namespace_id
}

output "servicebus_queues" {
  description = "Map of created Service Bus queues"
  value       = module.example.servicebus_queues
}

output "servicebus_topics" {
  description = "Map of created Service Bus topics"
  value       = module.example.servicebus_topics
}

output "servicebus_private_endpoint" {
  description = "Private endpoint configuration"
  value       = module.example.servicebus_private_endpoint
}
