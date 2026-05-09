output "db_instance_connection_name" {
  description = "The connection name of the Cloud SQL instance"
  value       = google_sql_database_instance.postgres_instance.connection_name
}

output "db_name" {
  description = "The database name"
  value       = google_sql_database.n8n_database.name
}

output "db_user" {
  description = "The database user"
  value       = google_sql_user.n8n_user.name
}

output "service_account_email" {
  description = "The email of the n8n service account"
  value       = google_service_account.n8n_sa.email
}

output "db_password_secret_id" {
  description = "The ID of the Secret Manager secret containing the database password"
  value       = google_secret_manager_secret.db_password_secret.secret_id
}

output "encryption_key_secret_id" {
  description = "The ID of the Secret Manager secret containing the n8n encryption key"
  value       = google_secret_manager_secret.encryption_key_secret.secret_id
}

output "cloud_run_url" {
  description = "The URL of the n8n Cloud Run service"
  value       = google_cloud_run_v2_service.n8n.uri
}
