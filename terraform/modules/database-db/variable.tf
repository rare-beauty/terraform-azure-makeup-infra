############################
# Common
############################
variable "db_engine" {
  description = "Which engine to create: postgres | mssql | cosmos_mongo"
  type        = string
  validation {
    condition     = contains(["postgres", "mssql", "cosmos_mongo"], var.db_engine)
    error_message = "db_engine must be one of: postgres, mssql, cosmos_mongo."
  }
}

variable "name_prefix" {
  description = "Unique name prefix per engine/account/server."
  type        = string
}

variable "db_name" {
  description = "Logical database name."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the resource group."
  type        = string
}

variable "location" {
  description = "Azure region for resources."
  type        = string
}

variable "key_vault_id" {
  description = "ID of the Key Vault where the connection string will be stored."
  type        = string
}

variable "kv_secret_name" {
  description = "Secret name inside Key Vault."
  type        = string
  default     = "db-connection"
}

variable "tags" {
  description = "Tags to apply to resources."
  type        = map(string)
  default     = {}
}

############################
# Postgres options
############################
variable "pg_version" {
  type    = string
  default = "16"
}

variable "pg_sku_name" {
  type    = string
  default = "B_Standard_B1ms"
}

variable "pg_storage_mb" {
  type    = number
  default = 32768
}

variable "pg_backup_retention_days" {
  type    = number
  default = 7
}

variable "pg_high_availability" {
  description = "Disabled | ZoneRedundant | SameZone"
  type        = string
  default     = "Disabled"
}

variable "pg_zone" {
  type    = string
  default = null
}

variable "pg_public_access_enabled" {
  type    = bool
  default = true
}

variable "pg_temp_allow_all_firewall" {
  type        = bool
  default     = true
  description = "Temporary: allow all IPs for PostgreSQL; set to false for production."
}

variable "pg_admin_username" {
  type    = string
  default = "appadmin"
}

variable "pg_admin_password" {
  type      = string
  default   = null
  sensitive = true
}

############################
# MSSQL options
############################
variable "sql_public_network_access_enabled" {
  type    = bool
  default = true
}

variable "sql_allow_azure_services" {
  type    = bool
  default = false
}

variable "sql_extra_firewall_rules" {
  type = list(object({
    name     = string
    start_ip = string
    end_ip   = string
  }))
  default = []
}

variable "sql_admin_username" {
  type    = string
  default = "dbadmin"
}

variable "sql_admin_password" {
  type      = string
  default   = null
  sensitive = true
}

variable "sql_db_sku_name" {
  type    = string
  default = "S0"
}

variable "sql_db_max_size_gb" {
  type    = number
  default = 10
}

variable "sql_db_zone_redundant" {
  type    = bool
  default = false
}

############################
# Cosmos Mongo options
############################
variable "cosmos_enable_free_tier" {
  type    = bool
  default = false
}

variable "cosmos_public_network_access_enabled" {
  type    = bool
  default = true
}
