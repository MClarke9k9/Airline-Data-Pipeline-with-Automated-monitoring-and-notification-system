data "azurerm_resource_group" "rg" {
  name = var.resource_group_name
}

resource "random_string" "suffix" {
  length  = 6
  special = false
  upper   = false
}

# --------------------------------------------------
# Storage Account for Airline Data
# --------------------------------------------------

resource "azurerm_storage_account" "airline_data" {
  name                     = "airlinedata${var.name_suffix}${random_string.suffix.result}"
  resource_group_name      = data.azurerm_resource_group.rg.name
  location                 = data.azurerm_resource_group.rg.location

  account_tier             = "Standard"
  account_replication_type = "LRS"
  account_kind             = "StorageV2"

  is_hns_enabled                    = true
  allow_nested_items_to_be_public   = true
  shared_access_key_enabled         = true
  min_tls_version                   = "TLS1_2"
}

resource "azurerm_storage_data_lake_gen2_filesystem" "airline_data" {
  name               = "airline-data"
  storage_account_id = azurerm_storage_account.airline_data.id
}

resource "azurerm_storage_data_lake_gen2_path" "raw_directory" {
  path               = "raw"
  filesystem_name    = azurerm_storage_data_lake_gen2_filesystem.airline_data.name
  storage_account_id = azurerm_storage_account.airline_data.id
  resource           = "directory"
}

resource "azurerm_storage_data_lake_gen2_path" "processed_directory" {
  path               = "processed"
  filesystem_name    = azurerm_storage_data_lake_gen2_filesystem.airline_data.name
  storage_account_id = azurerm_storage_account.airline_data.id
  resource           = "directory"
}

resource "azurerm_storage_blob" "flight_delays_csv" {
  name                   = "raw/flight_delays.csv"
  storage_account_name   = azurerm_storage_account.airline_data.name
  storage_container_name = azurerm_storage_data_lake_gen2_filesystem.airline_data.name
  type                   = "Block"
  source                 = "${path.module}/flight_delays.csv"

  depends_on = [
    azurerm_storage_data_lake_gen2_path.raw_directory
  ]
}

# --------------------------------------------------
# Storage Account for ADF Logs
# --------------------------------------------------

resource "azurerm_storage_account" "adf_logs" {
  name                     = "adflogs${random_string.suffix.result}"
  resource_group_name      = data.azurerm_resource_group.rg.name
  location                 = data.azurerm_resource_group.rg.location

  account_tier             = "Standard"
  account_replication_type = "LRS"
  account_kind             = "StorageV2"

  allow_nested_items_to_be_public = true
  min_tls_version                 = "TLS1_2"

  blob_properties {
    cors_rule {
      allowed_origins    = ["*"]
      allowed_methods    = ["GET", "PUT", "POST", "DELETE"]
      allowed_headers    = ["*"]
      exposed_headers    = ["*"]
      max_age_in_seconds = 200
    }
  }
}

# --------------------------------------------------
# Azure Data Factory
# --------------------------------------------------

resource "azurerm_data_factory" "adf" {
  name                = "airlinedatafactory${var.name_suffix}${random_string.suffix.result}"
  location            = data.azurerm_resource_group.rg.location
  resource_group_name = data.azurerm_resource_group.rg.name

  identity {
    type = "SystemAssigned"
  }
}

# --------------------------------------------------
# Role Assignment for ADF Managed Identity
# --------------------------------------------------

resource "azurerm_role_assignment" "adf_storage_access" {
  scope                = azurerm_storage_account.airline_data.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = azurerm_data_factory.adf.identity[0].principal_id
}

# --------------------------------------------------
# ADF Linked Services
# --------------------------------------------------

resource "azurerm_data_factory_linked_service_data_lake_storage_gen2" "source" {
  name            = "AzureDatalakestorage1_source"
  data_factory_id = azurerm_data_factory.adf.id
  url             = "https://${azurerm_storage_account.airline_data.name}.dfs.core.windows.net"

  use_managed_identity = true

  depends_on = [
    azurerm_role_assignment.adf_storage_access
  ]
}

resource "azurerm_data_factory_linked_service_data_lake_storage_gen2" "sink" {
  name            = "AzureDataLakeStorage2_sink"
  data_factory_id = azurerm_data_factory.adf.id
  url             = "https://${azurerm_storage_account.airline_data.name}.dfs.core.windows.net"

  use_managed_identity = true

  depends_on = [
    azurerm_role_assignment.adf_storage_access
  ]
}

# --------------------------------------------------
# ADF Datasets
# --------------------------------------------------

resource "azurerm_data_factory_dataset_delimited_text" "raw_dataset" {
  name                = "airlinerawdata"
  data_factory_id     = azurerm_data_factory.adf.id
  linked_service_name = azurerm_data_factory_linked_service_data_lake_storage_gen2.source.name

  column_delimiter    = ","
  row_delimiter       = "\n"
  encoding            = "UTF-8"
  first_row_as_header = true

  azure_blob_fs_location {
    file_system = azurerm_storage_data_lake_gen2_filesystem.airline_data.name
    path        = "raw"
    filename    = "flight_delays.csv"
  }
}

resource "azurerm_data_factory_dataset_delimited_text" "processed_dataset" {
  name                = "airlineprocesseddata"
  data_factory_id     = azurerm_data_factory.adf.id
  linked_service_name = azurerm_data_factory_linked_service_data_lake_storage_gen2.sink.name

  column_delimiter    = ","
  row_delimiter       = "\n"
  encoding            = "UTF-8"
  first_row_as_header = true

  azure_blob_fs_location {
    file_system = azurerm_storage_data_lake_gen2_filesystem.airline_data.name
    path        = "processed"
    filename    = "flight_delays_processed.csv"
  }
}

# --------------------------------------------------
# ADF Pipeline
# --------------------------------------------------

resource "azurerm_data_factory_pipeline" "copy_pipeline" {
  name            = "CopyAirlineDataPipeline"
  data_factory_id = azurerm_data_factory.adf.id

  activities_json = jsonencode([
    {
      name = "CopyAirlineData"
      type = "Copy"

      inputs = [
        {
          referenceName = azurerm_data_factory_dataset_delimited_text.raw_dataset.name
          type          = "DatasetReference"
        }
      ]

      outputs = [
        {
          referenceName = azurerm_data_factory_dataset_delimited_text.processed_dataset.name
          type          = "DatasetReference"
        }
      ]

      typeProperties = {
        source = {
          type = "DelimitedTextSource"
        }

        sink = {
          type = "DelimitedTextSink"
        }
      }
    }
  ])

  depends_on = [
    azurerm_storage_blob.flight_delays_csv,
    azurerm_data_factory_dataset_delimited_text.raw_dataset,
    azurerm_data_factory_dataset_delimited_text.processed_dataset
  ]
}

# --------------------------------------------------
# Diagnostic Settings for ADF Logs
# --------------------------------------------------

resource "azurerm_monitor_diagnostic_setting" "adf_logs" {
  name               = "adflogs"
  target_resource_id = azurerm_data_factory.adf.id
  storage_account_id = azurerm_storage_account.adf_logs.id

  enabled_log {
    category = "PipelineRuns"
  }

  enabled_log {
    category = "ActivityRuns"
  }

  enabled_log {
    category = "TriggerRuns"
  }

  metric {
    category = "AllMetrics"
    enabled  = true
  }
}