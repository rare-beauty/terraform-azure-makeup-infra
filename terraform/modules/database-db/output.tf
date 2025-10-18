output "engine" {
  value = var.db_engine
}

# Postgres outputs (null if not selected)
output "postgres_fqdn" {
  value = try(azurerm_postgresql_flexible_server.pg[0].fqdn, null)
}

# MSSQL outputs (null if not selected)
output "mssql_server_fqdn" {
  value = try(azurerm_mssql_server.sql[0].fully_qualified_domain_name, null)
}

# Cosmos outputs (null if not selected)
output "cosmos_account_name" {
  value = try(azurerm_cosmosdb_account.cos[0].name, null)
}

# Always
output "kv_secret_name" {
  value = azurerm_key_vault_secret.db_connection.name
}