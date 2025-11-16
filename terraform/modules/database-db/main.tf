#########################################
# PASSWORDS (only when needed)
#########################################

resource "random_password" "pg_admin" {
  count   = var.db_engine == "postgres" && var.pg_admin_password == null ? 1 : 0
  length  = 24
  special = true
}

resource "random_password" "sql_admin" {
  count   = var.db_engine == "mssql" && var.sql_admin_password == null ? 1 : 0
  length  = 24
  special = true
}

#########################################
# POSTGRES FLEXIBLE SERVER
#########################################

resource "azurerm_postgresql_flexible_server" "pg" {
  count                 = var.db_engine == "postgres" ? 1 : 0
  name                  = var.name_prefix
  resource_group_name   = var.resource_group_name
  location              = var.location
  version               = var.pg_version
  sku_name              = var.pg_sku_name
  storage_mb            = var.pg_storage_mb
  backup_retention_days = var.pg_backup_retention_days
  zone                  = var.pg_zone

  administrator_login           = var.pg_admin_username
  administrator_password        = coalesce(var.pg_admin_password, try(random_password.pg_admin[0].result, null))
  public_network_access_enabled = var.pg_public_access_enabled

  dynamic "high_availability" {
    for_each = var.pg_high_availability != "Disabled" ? [1] : []
    content {
      mode                      = var.pg_high_availability
      standby_availability_zone = var.pg_zone
    }
  }

  tags = var.tags
}

resource "azurerm_postgresql_flexible_server_firewall_rule" "pg_allow_all" {
  count            = var.db_engine == "postgres" && var.pg_public_access_enabled && var.pg_temp_allow_all_firewall ? 1 : 0
  name             = "allow-all-temp"
  server_id        = azurerm_postgresql_flexible_server.pg[0].id
  start_ip_address = "0.0.0.0"
  end_ip_address   = "255.255.255.255"
}

resource "azurerm_postgresql_flexible_server_database" "pg_db" {
  count     = var.db_engine == "postgres" ? 1 : 0
  name      = var.db_name
  server_id = azurerm_postgresql_flexible_server.pg[0].id
  charset   = "UTF8"
  collation = "en_US.utf8"
}

#########################################
# MSSQL SERVER
#########################################

resource "azurerm_mssql_server" "sql" {
  count                         = var.db_engine == "mssql" ? 1 : 0
  name                          = "${var.name_prefix}-sqlsrv"
  resource_group_name           = var.resource_group_name
  location                      = var.location
  version                       = "12.0"
  administrator_login           = var.sql_admin_username
  administrator_login_password  = coalesce(var.sql_admin_password, try(random_password.sql_admin[0].result, null))
  public_network_access_enabled = var.sql_public_network_access_enabled
  tags                          = var.tags
}

resource "azurerm_mssql_firewall_rule" "sql_allow_azure" {
  count            = var.db_engine == "mssql" && var.sql_allow_azure_services ? 1 : 0
  name             = "AllowAzureServices"
  server_id        = azurerm_mssql_server.sql[0].id
  start_ip_address = "0.0.0.0"
  end_ip_address   = "0.0.0.0"
}

resource "azurerm_mssql_firewall_rule" "sql_extra" {
  for_each = var.db_engine == "mssql" ? { for r in var.sql_extra_firewall_rules : r.name => r } : {}
  name             = each.value.name
  server_id        = azurerm_mssql_server.sql[0].id
  start_ip_address = each.value.start_ip
  end_ip_address   = each.value.end_ip
}

resource "azurerm_mssql_database" "sql_db" {
  count          = var.db_engine == "mssql" ? 1 : 0
  name           = var.db_name
  server_id      = azurerm_mssql_server.sql[0].id
  sku_name       = var.sql_db_sku_name
  max_size_gb    = var.sql_db_max_size_gb
  zone_redundant = var.sql_db_zone_redundant
  tags           = var.tags
}

#########################################
# COSMOS DB FOR MONGODB
#########################################

resource "azurerm_cosmosdb_account" "cos" {
  count               = var.db_engine == "cosmos_mongo" ? 1 : 0
  name                = var.name_prefix
  resource_group_name = var.resource_group_name
  location            = var.location
  offer_type          = "Standard"
  kind                = "MongoDB"

  capabilities {
    name = "EnableMongo"
  }

  consistency_policy {
    consistency_level = "Session"
  }

  geo_location {
    location          = var.location
    failover_priority = 0
  }

  public_network_access_enabled = var.cosmos_public_network_access_enabled
  tags                          = var.tags
}

resource "azurerm_cosmosdb_mongo_database" "cos_db" {
  count               = var.db_engine == "cosmos_mongo" ? 1 : 0
  account_name        = azurerm_cosmosdb_account.cos[0].name
  resource_group_name = var.resource_group_name
  name                = var.db_name
}

#########################################
# CONNECTION STRINGS (ALL ENGINES)
#########################################

locals {

  #########################################
  # Postgres & MSSQL passwords
  #########################################

  pg_password  = var.pg_admin_password  != null ? var.pg_admin_password  : try(random_password.pg_admin[0].result, null)
  sql_password = var.sql_admin_password != null ? var.sql_admin_password : try(random_password.sql_admin[0].result, null)

  #########################################
  # Postgres connection string
  #########################################

  pg_conn = var.db_engine == "postgres" ? format(
    "Host=%s;Port=5432;Database=%s;User Id=%s;Password=%s;Ssl Mode=Require",
    azurerm_postgresql_flexible_server.pg[0].fqdn,
    azurerm_postgresql_flexible_server_database.pg_db[0].name,
    var.pg_admin_username,
    local.pg_password
  ) : null

  #########################################
  # MSSQL connection string
  #########################################

  sql_conn = var.db_engine == "mssql" ? format(
    "Server=tcp:%s,1433;Initial Catalog=%s;Persist Security Info=False;User ID=%s;Password=%s;MultipleActiveResultSets=False;Encrypt=True;TrustServerCertificate=False;Connection Timeout=30;",
    azurerm_mssql_server.sql[0].fully_qualified_domain_name,
    azurerm_mssql_database.sql_db[0].name,
    var.sql_admin_username,
    local.sql_password
  ) : null

  #########################################
  # CosmosDB (MongoDB) FIXED CONNECTION STRING
  #########################################

  cosmos_key  = var.db_engine == "cosmos_mongo" ? try(azurerm_cosmosdb_account.cos[0].primary_key, null) : null
  cosmos_host = var.db_engine == "cosmos_mongo" ? format("%s.mongo.cosmos.azure.com:10255", azurerm_cosmosdb_account.cos[0].name) : null
  cosmos_user = var.db_engine == "cosmos_mongo" ? azurerm_cosmosdb_account.cos[0].name : null

  cosmos_conn = var.db_engine == "cosmos_mongo" ? (
    local.cosmos_key != null && local.cosmos_host != null
      ? format(
          "mongodb://%s:%s@%s/%s?ssl=true&retrywrites=false&maxIdleTimeMS=120000&appName=%s",
          local.cosmos_user,
          local.cosmos_key,
          local.cosmos_host,
          var.db_name,
          local.cosmos_user
        )
      : null
  ) : null

  #########################################
  # FINAL selected connection
  #########################################

  selected_conn = coalesce(local.pg_conn, local.sql_conn, local.cosmos_conn)
}

#########################################
# STORE IN KEY VAULT
#########################################

resource "azurerm_key_vault_secret" "db_connection" {
  name         = var.kv_secret_name
  value        = local.selected_conn
  key_vault_id = var.key_vault_id
  content_type = "text/plain"
  tags         = var.tags

  lifecycle {
    precondition {
      condition     = local.selected_conn != null
      error_message = "No connection string generated — check db_engine."
    }
  }
}
