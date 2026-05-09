variable "project_id" {
  description = "The GCP project ID"
  type        = string
  default     = "n8n-gcp-495807"
}

variable "region" {
  description = "The GCP region for resources"
  type        = string
  default     = "us-central1"
}

variable "db_instance_name" {
  description = "Name for the Cloud SQL instance"
  type        = string
  default     = "n8n-postgres"
}

variable "db_version" {
  description = "Postgres database version"
  type        = string
  default     = "POSTGRES_18"
}

variable "db_tier" {
  description = "Cloud SQL machine tier"
  type        = string
  default     = "db-f1-micro"
}

variable "db_name" {
  description = "Postgres database name"
  type        = string
  default     = "n8n"
}

variable "db_user" {
  description = "Postgres user name"
  type        = string
  default     = "n8n-user"
}
