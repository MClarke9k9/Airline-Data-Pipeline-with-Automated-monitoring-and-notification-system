output "airline_storage_account_name" {
  value = azurerm_storage_account.airline_data.name
}

output "airline_container_name" {
  value = azurerm_storage_data_lake_gen2_filesystem.airline_data.name
}

output "raw_csv_path" {
  value = "airline-data/raw/flight_delays.csv"
}

output "processed_csv_path" {
  value = "airline-data/processed/flight_delays_processed.csv"
}

output "adf_name" {
  value = azurerm_data_factory.adf.name
}

output "adf_log_storage_account_name" {
  value = azurerm_storage_account.adf_logs.name
}

output "pipeline_name" {
  value = azurerm_data_factory_pipeline.copy_pipeline.name
}