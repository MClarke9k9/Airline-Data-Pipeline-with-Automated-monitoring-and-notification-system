# Airline Data Pipeline with Azure Data Factory (Terraform)
<img width="1935" height="861" alt="adp" src="https://github.com/user-attachments/assets/3a24c8e3-3f09-482c-ad3e-c582bc14646a" />

## Overview
This project demonstrates how to build a complete data pipeline in Azure using Terraform. It provisions infrastructure and automates a data ingestion workflow using Azure Data Factory and Azure Data Lake Storage Gen2.

The pipeline reads a CSV file (`flight_delays.csv`) from a **raw** folder, processes it, and outputs it into a **processed** folder. It also enables logging and monitoring through Azure Storage.

---

# Architecture

```text
Local CSV File
      │
      ▼
Azure Data Lake Gen2 (raw)
      │
      ▼
Azure Data Factory Pipeline
      │
      ▼
Azure Data Lake Gen2 (processed)
      │
      ▼
ADF Diagnostic Logs → Log Storage Account
```

---

# Technologies Used

- Terraform
- Azure Data Factory (ADF)
- Azure Data Lake Storage Gen2
- Azure Storage Accounts
- Azure Monitor (Diagnostics)
- Azure CLI

---

# Project Structure

```text
ADF-Airline-Data-Terraform/
│
├── providers.tf
├── variables.tf
├── main.tf
├── outputs.tf
├── flight_delays.csv
└── README.md
```

---

# Prerequisites

## Install Terraform

```bash
brew tap hashicorp/tap
brew install hashicorp/tap/terraform
```

Verify:

```bash
terraform version
```

---

## Install Azure CLI

```bash
brew install azure-cli
```

Verify:

```bash
az version
```

---

## Login to Azure

```bash
az login
```

---

# Azure Requirements

- Azure Subscription
- Existing Resource Group (e.g. `rg_eastus_XXXXX`)
- Contributor or Owner access

---

# Deployment Steps

## Step 1: Place CSV File

Ensure your dataset file is present:

```text
flight_delays.csv
```

Place it in the root Terraform directory.

---

## Step 2: Initialize Terraform

```bash
terraform init
```

---

## Step 3: Format Code

```bash
terraform fmt
```

---

## Step 4: Validate Configuration

```bash
terraform validate
```

---

## Step 5: Plan Deployment

```bash
terraform plan \
-var="resource_group_name=rg_eastus_XXXXX"
```

---

## Step 6: Apply Deployment

```bash
terraform apply \
-var="resource_group_name=rg_eastus_XXXXX"
```

Type:

```text
yes
```

when prompted.

---

# Resources Created

## Data Lake Storage Account

- Hierarchical Namespace enabled (Gen2)
- Public access enabled for containers
- Container (filesystem): `airline-data`
- Directories:
  - `raw`
  - `processed`
<img width="899" height="826" alt="Screenshot 2026-05-12 at 5 31 23 PM" src="https://github.com/user-attachments/assets/1616bd22-9cd3-4834-b073-b2193f60de77" />
---

## Uploaded File

- `flight_delays.csv` → stored in:

```text
airline-data/raw/
```

<img width="571" height="878" alt="Screenshot 2026-05-12 at 5 34 44 PM" src="https://github.com/user-attachments/assets/503f763f-610d-4944-82c4-39d581403b09" />
<img width="579" height="880" alt="Screenshot 2026-05-12 at 5 34 54 PM" src="https://github.com/user-attachments/assets/ac842318-4793-4b78-8beb-26136ac7b12b" />

---

## Azure Data Factory

- System-assigned managed identity
- Pipeline: `CopyAirlineDataPipeline`

---

## Linked Services

- Source: Data Lake Gen2
- Sink: Data Lake Gen2

---

## Datasets

- `airlinerawdata` (input CSV)
- `airlineprocesseddata` (output CSV)

---

## Pipeline

Copies data:

```text
raw/flight_delays.csv → processed/flight_delays_processed.csv
```

---

## Log Storage Account

- Stores ADF diagnostic logs
- CORS enabled

---

# Run the Pipeline

## Get ADF Name

```bash
terraform output adf_name
```

---

## Trigger Pipeline

```bash
az datafactory pipeline create-run \
  --resource-group rg_eastus_XXXXX \
  --factory-name <adf-name> \
  --name CopyAirlineDataPipeline
```

---

# Verify Output

Navigate in Azure Portal:

```text
Storage Account
→ Containers
→ airline-data
→ processed
```

You should see:

```text
flight_delays_processed.csv
```

---

# Verify Logs

Go to:

```text
Log Storage Account
→ Containers
```

Look for:

```text
insights-logs-pipelineruns
insights-logs-activityruns
insights-logs-triggerruns
```

Browse folders and open `.json` logs.

---

# Troubleshooting

## Pipeline Not Running

- Ensure ADF has correct permissions
- Check role assignment: `Storage Blob Data Contributor`

---

## CSV Not Found

- Verify file exists in:

```text
raw/flight_delays.csv
```

---

## Logs Not Showing

- Wait 2–3 minutes after pipeline run
- Ensure diagnostic settings are enabled

---

## Azure Authentication Issues

```bash
az login
```

---

## Terraform Provider Error

Use:

```hcl
provider "azurerm" {
  features {}
  resource_provider_registrations = "none"
}
```

---

# Cleanup

To avoid Azure charges:

```bash
terraform destroy \
-var="resource_group_name=rg_eastus_XXXXX"
```

---

# Skills Demonstrated

- Terraform (Infrastructure as Code)
- Azure Data Factory Pipelines
- Data Lake Gen2 Architecture
- Cloud Data Engineering
- CSV Data Processing
- Azure Monitoring & Logging
- Managed Identity & RBAC
- End-to-End Data Pipeline Deployment

---

# Summary

This project simulates a real-world data engineering workflow by:

- Ingesting raw data
- Processing it via pipeline
- Storing outputs
- Capturing logs for monitoring
