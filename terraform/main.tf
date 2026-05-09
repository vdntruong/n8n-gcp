# ------------------------------------------------------------------------------
# APIs to enable
# ------------------------------------------------------------------------------
resource "google_project_service" "sqladmin" {
  service            = "sqladmin.googleapis.com"
  disable_on_destroy = false
}

resource "google_project_service" "secretmanager" {
  service            = "secretmanager.googleapis.com"
  disable_on_destroy = false
}

resource "google_project_service" "run" {
  service            = "run.googleapis.com"
  disable_on_destroy = false
}

# ------------------------------------------------------------------------------
# Service Account: n8n-sa
# ------------------------------------------------------------------------------
resource "google_service_account" "n8n_sa" {
  account_id   = "n8n-sa"
  display_name = "n8n Service Account"
}

resource "google_project_iam_member" "n8n_sql_client" {
  project = var.project_id
  role    = "roles/cloudsql.client"
  member  = "serviceAccount:${google_service_account.n8n_sa.email}"
}

resource "google_project_iam_member" "n8n_secret_accessor" {
  project = var.project_id
  role    = "roles/secretmanager.secretAccessor"
  member  = "serviceAccount:${google_service_account.n8n_sa.email}"
}

# ------------------------------------------------------------------------------
# 1. Postgres Instance
# ------------------------------------------------------------------------------
resource "google_sql_database_instance" "postgres_instance" {
  name             = var.db_instance_name
  database_version = var.db_version
  region           = var.region

  settings {
    edition = "ENTERPRISE"
    tier    = var.db_tier

    disk_type       = "PD_HDD"
    disk_size       = 10
    disk_autoresize = false

    availability_type = "ZONAL"

    backup_configuration {
      enabled = false
    }

    ip_configuration {
      ipv4_enabled = true
    }
  }

  deletion_protection = false

  depends_on = [google_project_service.sqladmin]
}

# ------------------------------------------------------------------------------
# 1.1 Postgres Database
# ------------------------------------------------------------------------------
resource "google_sql_database" "n8n_database" {
  name     = var.db_name
  instance = google_sql_database_instance.postgres_instance.name
}

# ------------------------------------------------------------------------------
# Random Password & Encryption Key Generation
# ------------------------------------------------------------------------------
resource "random_password" "n8n_db_password" {
  length           = 16
  special          = true
  override_special = "!#$%&*()-_=+[]{}<>:?"
}

resource "random_password" "n8n_encryption_key" {
  length  = 32
  special = true
}

# ------------------------------------------------------------------------------
# 1.2 Postgres User
# ------------------------------------------------------------------------------
resource "google_sql_user" "n8n_user" {
  name     = var.db_user
  instance = google_sql_database_instance.postgres_instance.name
  password = random_password.n8n_db_password.result
}

# ------------------------------------------------------------------------------
# 3. Secret Manager
# ------------------------------------------------------------------------------
resource "google_secret_manager_secret" "db_password_secret" {
  secret_id = "n8n-user-password"

  replication {
    auto {}
  }

  depends_on = [google_project_service.secretmanager]
}

resource "google_secret_manager_secret_version" "db_password_secret_version" {
  secret      = google_secret_manager_secret.db_password_secret.id
  secret_data = random_password.n8n_db_password.result
}

resource "google_secret_manager_secret" "encryption_key_secret" {
  secret_id = "n8n-encryption-key"

  replication {
    auto {}
  }

  depends_on = [google_project_service.secretmanager]
}

resource "google_secret_manager_secret_version" "encryption_key_secret_version" {
  secret      = google_secret_manager_secret.encryption_key_secret.id
  secret_data = random_password.n8n_encryption_key.result
}

# ------------------------------------------------------------------------------
# 4. Cloud Run
# ------------------------------------------------------------------------------
resource "google_cloud_run_v2_service" "n8n" {
  name     = "n8n-container"
  location = var.region
  ingress  = "INGRESS_TRAFFIC_ALL"

  template {
    service_account = google_service_account.n8n_sa.email

    scaling {
      min_instance_count = 1
      max_instance_count = 1
    }

    volumes {
      name = "cloudsql"
      cloud_sql_instance {
        instances = [google_sql_database_instance.postgres_instance.connection_name]
      }
    }

    containers {
      image = "n8nio/n8n:latest"

      ports {
        container_port = 5678
      }

      env {
        name  = "N8N_PORT"
        value = "5678"
      }
      env {
        name  = "N8N_PROTOCOL"
        value = "https"
      }
      env {
        name  = "DB_TYPE"
        value = "postgresdb"
      }
      env {
        name  = "N8N_ENDPOINT_HEALTH"
        value = "health"
      }
      env {
        name  = "DB_POSTGRESDB_HOST"
        value = "/cloudsql/${google_sql_database_instance.postgres_instance.connection_name}"
      }
      env {
        name  = "DB_POSTGRESDB_PORT"
        value = "5432"
      }
      env {
        name  = "DB_POSTGRESDB_DATABASE"
        value = google_sql_database.n8n_database.name
      }
      env {
        name  = "DB_POSTGRESDB_USER"
        value = google_sql_user.n8n_user.name
      }
      env {
        name  = "DB_POSTGRESDB_SCHEMA"
        value = "public"
      }

      env {
        name = "DB_POSTGRESDB_PASSWORD"
        value_source {
          secret_key_ref {
            secret  = google_secret_manager_secret.db_password_secret.secret_id
            version = "latest"
          }
        }
      }

      env {
        name = "N8N_ENCRYPTION_KEY"
        value_source {
          secret_key_ref {
            secret  = google_secret_manager_secret.encryption_key_secret.secret_id
            version = "latest"
          }
        }
      }

      volume_mounts {
        name       = "cloudsql"
        mount_path = "/cloudsql"
      }

      resources {
        cpu_idle = false
        limits = {
          cpu    = "1"
          memory = "1024Mi"
        }
      }
    }
  }

  depends_on = [
    google_project_service.run,
    google_secret_manager_secret_version.db_password_secret_version,
    google_secret_manager_secret_version.encryption_key_secret_version,
    google_project_iam_member.n8n_secret_accessor # ensure SA can access secrets
  ]
}

resource "google_cloud_run_v2_service_iam_member" "public_access" {
  location = google_cloud_run_v2_service.n8n.location
  project  = google_cloud_run_v2_service.n8n.project
  name     = google_cloud_run_v2_service.n8n.name
  role     = "roles/run.invoker"
  member   = "allUsers"
}
