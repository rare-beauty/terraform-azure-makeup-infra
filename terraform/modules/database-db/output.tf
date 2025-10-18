############################
# Outputs
############################

# Which engine was provisioned
output "engine" {
  value = var.db_engine
}

# Resolved connection string (may be null if no engine selected)
output "connection_string" {
  value     = local.selected_conn
  sensitive = true
}

# Key Vault secret ID (only when the secret was created)
output "kv_secret_id"   { value = azurerm_key_vault_secret.db_connection.id }

# Key Vault secret name (only when the secret was created)
output "kv_secret_name" { value = azurerm_key_vault_secret.db_connection.name }

# Helpful per-engine refs (null when not applicable)
output "postgres_server_fqdn" {
  value = var.db_engine == "postgres" ? azurerm_postgresql_flexible_server.pg[0].fqdn : null
}

output "mssql_server_fqdn" {
  value = var.db_engine == "mssql" ? azurerm_mssql_server.sql[0].fully_qualified_domain_name : null
}

output "cosmos_account_name" {
  value = var.db_engine == "cosmos_mongo" ? azurerm_cosmosdb_account.cos[0].name : null
}
