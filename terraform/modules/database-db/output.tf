#########################################
# Generic Outputs
#########################################

output "engine" {
  description = "The selected database engine."
  value       = var.db_engine
}

output "connection_string" {
  description = "Final database connection string stored in Key Vault."
  value       = local.selected_conn
  sensitive   = true
}

output "kv_secret_id" {
  description = "The Key Vault secret ID where the connection string is stored."
  value       = azurerm_key_vault_secret.db_connection.id
}

output "kv_secret_name" {
  description = "The Key Vault secret name where the connection string is stored."
  value       = azurerm_key_vault_secret.db_connection.name
}

#########################################
# Postgres-specific Outputs
#########################################

output "postgres_server_fqdn" {
  description = "FQDN of the PostgreSQL Flexible Server (null if not postgres)."
  value       = var.db_engine == "postgres" ? azurerm_postgresql_flexible_server.pg[0].fqdn : null
}

#########################################
# MSSQL-specific Outputs
#########################################

output "mssql_server_fqdn" {
  description = "FQDN of the MSSQL server (null if not mssql)."
  value       = var.db_engine == "mssql" ? azurerm_mssql_server.sql[0].fully_qualified_domain_name : null
}

#########################################
# Cosmos Mongo-specific Outputs
#########################################

output "cosmos_account_name" {
  description = "Cosmos DB account name (null if not cosmos_mongo)."
  value       = var.db_engine == "cosmos_mongo" ? azurerm_cosmosdb_account.cos[0].name : null
}

output "cosmos_connection_preview" {
  description = "A masked preview of the Cosmos Mongo connection string (useful for debugging)."
  value       = var.db_engine == "cosmos_mongo" ? format("mongodb://%s:*****@...", azurerm_cosmosdb_account.cos[0].name) : null
  sensitive   = false
}
