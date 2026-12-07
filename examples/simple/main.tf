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
  name     = "rg-servicebus-simple-example"
  location = "West Europe"
}

# Simple example of module usage
module "example" {
  source = "../.."

  custom_name         = "simple"
  environment         = "example"
  location            = azurerm_resource_group.example.location
  location_short      = "weu"
  resource_group_name = azurerm_resource_group.example.name

  sku = "Standard"

  queues = [
    {
      name = "orders"
    }
  ]
}

output "servicebus_namespace_id" {
  description = "ID of the Service Bus namespace"
  value       = module.example.servicebus_namespace_id
}
