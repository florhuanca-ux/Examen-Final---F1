# ============================================================================
# Trabajo final - Data Warehouse Formula 1 (dw_formula_1)
# Infraestructura: RAW (Storage) -> Bronze/Silver/Gold (Azure SQL) + ADF
# Basado en el main.tf del trabajo anterior (hospital), con estos cambios:
#   - Contrasena y datos personales salen a variables (terraform.tfvars, que NO
#     se sube a GitHub).
#   - Firewall abierto a Internet para que el magister pueda conectarse.
#   - Se agrega Storage Account (capa RAW) y se suben solo los 7 CSV necesarios.
#   - Se crean en ADF los Linked Services a Blob y SQL.
# ============================================================================

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.100"
    }
    http = {
      source  = "hashicorp/http"
      version = "~> 3.4"
    }
  }
}

# Autenticacion: ejecuta antes
#   az login --scope "https://management.core.windows.net//.default"
provider "azurerm" {
  features {}
  subscription_id = var.subscription_id
}

# Detecta tu IP publica automaticamente (para el firewall de SQL).
data "http" "mi_ip" {
  url = "https://api.ipify.org"
}

locals {
  mi_ip = var.mi_ip != "" ? var.mi_ip : chomp(data.http.mi_ip.response_body)

  # Solo los archivos que usa el modelo Gold parte 1 (lap_times, qualifying,
  # standings, sprint_results, etc. se quedan fuera a proposito).
  raw_files = [
    "circuits.csv",
    "constructors.csv",
    "drivers.csv",
    "pit_stops.csv",
    "races.csv",
    "results.csv",
    "status.csv",
  ]

  tags = {
    proyecto = "dw_formula_1"
    materia  = "sistemas-soporte-decisiones"
  }
}

# ----------------------------------------------------------------------------
# 1. Grupo de recursos
# ----------------------------------------------------------------------------
resource "azurerm_resource_group" "rg" {
  name     = "rg-ucb-f1"
  location = var.location
  tags     = local.tags
}

# ----------------------------------------------------------------------------
# 2. Capa RAW: Storage Account + contenedor + CSV
# ----------------------------------------------------------------------------
resource "azurerm_storage_account" "raw" {
  name                     = "stucbf1${var.sufijo}" # minusculas, max 24 caracteres
  resource_group_name      = azurerm_resource_group.rg.name
  location                 = azurerm_resource_group.rg.location
  account_tier             = "Standard"
  account_replication_type = "LRS" # la opcion mas barata
  min_tls_version          = "TLS1_2"
  tags                     = local.tags
}

resource "azurerm_storage_container" "raw" {
  name                  = "raw"
  storage_account_name  = azurerm_storage_account.raw.name
  container_access_type = "private"
}

resource "azurerm_storage_blob" "csv" {
  for_each = toset(local.raw_files)

  name                   = "formula1/${each.value}"
  storage_account_name   = azurerm_storage_account.raw.name
  storage_container_name = azurerm_storage_container.raw.name
  type                   = "Block"
  source                 = "${path.module}/../data/${each.value}"
  content_md5            = filemd5("${path.module}/../data/${each.value}")
}

# ----------------------------------------------------------------------------
# 3. Azure SQL (Bronze / Silver / Gold en la misma base)
# ----------------------------------------------------------------------------
resource "azurerm_mssql_server" "sql" {
  name                         = "sql-ucb-f1-${var.sufijo}"
  resource_group_name          = azurerm_resource_group.rg.name
  location                     = azurerm_resource_group.rg.location
  version                      = "12.0"
  administrator_login          = var.sql_admin_user
  administrator_login_password = var.sql_admin_password
  minimum_tls_version          = "1.2"
  tags                         = local.tags
}

# Permite que Data Factory (servicio de Azure) se conecte a SQL.
resource "azurerm_mssql_firewall_rule" "azure_services" {
  name             = "AllowAzureServices"
  server_id        = azurerm_mssql_server.sql.id
  start_ip_address = "0.0.0.0"
  end_ip_address   = "0.0.0.0"
}

# Permite tu PC (sqlcmd, Azure Data Studio / SSMS, Tableau).
resource "azurerm_mssql_firewall_rule" "mi_ip" {
  name             = "MiIP"
  server_id        = azurerm_mssql_server.sql.id
  start_ip_address = local.mi_ip
  end_ip_address   = local.mi_ip
}

# Acceso abierto desde cualquier IP (pedido: el magister y otras personas deben
# poder conectarse desde Internet). Igual que en el trabajo del hospital.
resource "azurerm_mssql_firewall_rule" "abierto_internet" {
  name             = "AllowAll"
  server_id        = azurerm_mssql_server.sql.id
  start_ip_address = "0.0.0.0"
  end_ip_address   = "255.255.255.255"
}

# Serverless: se pausa sola cuando no la usas -> solo pagas almacenamiento.
resource "azurerm_mssql_database" "dw" {
  name                        = "dw_formula_1"
  server_id                   = azurerm_mssql_server.sql.id
  collation                   = "SQL_Latin1_General_CP1_CI_AS"
  sku_name                    = "GP_S_Gen5_1"
  max_size_gb                 = 5
  min_capacity                = 0.5
  auto_pause_delay_in_minutes = 60
  storage_account_type        = "Local"
  tags                        = local.tags
}

# ----------------------------------------------------------------------------
# 4. Ejecuta los scripts SQL con sqlcmd (igual que en el trabajo anterior).
#    Se vuelven a ejecutar solos si cambias alguno de los archivos .sql.
#    Todos son idempotentes (no borran datos al re-ejecutarse).
# ----------------------------------------------------------------------------
locals {
  sql_scripts = [
    "1_bronze.sql",      # tablas bronze.* (copia fiel de los CSV)
    "2_silver.sql",      # tablas silver.* vacias (destino de los Data Flows)
    "3_gold_parte1.sql", # modelo estrella del magister (6 dim + 2 hechos)
  ]
}

resource "terraform_data" "sql_scripts" {
  triggers_replace = [
    azurerm_mssql_database.dw.id,
    [for f in local.sql_scripts : filemd5("${path.module}/../sql/${f}")],
  ]

  depends_on = [azurerm_mssql_firewall_rule.mi_ip]

  provisioner "local-exec" {
    interpreter = ["/bin/bash", "-c"]

    environment = {
      SQL_SERVER      = azurerm_mssql_server.sql.fully_qualified_domain_name
      SQL_DATABASE    = azurerm_mssql_database.dw.name
      SQL_USER        = var.sql_admin_user
      SQLCMDPASSWORD  = var.sql_admin_password
      SQL_SCRIPT_DIR  = abspath("${path.module}/../sql")
      SQL_SCRIPT_LIST = join(";", local.sql_scripts)
    }

    command = <<-BASH
      set -e
      ok=0
      for i in $(seq 1 12); do
        sqlcmd -S "$SQL_SERVER" -d "$SQL_DATABASE" -U "$SQL_USER" -l 30 -Q "SELECT 1" >/dev/null 2>&1 && ok=1 && break
        echo "Esperando a que la base despierte ($i/12)..."
        sleep 10
      done
      [ "$ok" = 1 ] || { echo "No se pudo conectar a dw_formula_1"; exit 1; }
      IFS=';' read -ra S <<< "$SQL_SCRIPT_LIST"
      for s in "$${S[@]}"; do
        echo "Ejecutando $s"
        sqlcmd -S "$SQL_SERVER" -d "$SQL_DATABASE" -U "$SQL_USER" -b -r 1 -l 30 -i "$SQL_SCRIPT_DIR/$s"
      done
    BASH
  }
}

# ----------------------------------------------------------------------------
# 5. Azure Data Factory (vacio)
#    Los linked services, datasets, data flows y pipelines se crean a mano en
#    ADF Studio, paso a paso (ver docs/GUIA_PASO_2.md).
# ----------------------------------------------------------------------------
resource "azurerm_data_factory" "adf" {
  name                = "adf-ucb-f1-${var.sufijo}"
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
  tags                = local.tags

  identity {
    type = "SystemAssigned"
  }
}
