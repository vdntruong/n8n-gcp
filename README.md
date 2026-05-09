# n8n-gcp

This repository contains Terraform configurations to spin up a production-ready, serverless [n8n](https://n8n.io/) automation instance on Google Cloud Platform (GCP). It automatically provisions all necessary infrastructure, including networking, database, compute, and secure secret management.

# Project name 

n8n-gcp

## Project Resources

1. Cloud SQL (PostgreSQL)
   1. Cloud SQL Edition: Enterprise
   2. Edition Preset: Sandbox (General purpose - Shared core - 1 vCPU, 0.614GiB RAM)
   3. Storage: HDD 10 GB
      1. Disable automatic increases
      2. Standard backup tier
         1. Disable daily backup
         2. Dispare prevent instance deletion
         3. Backup retention: 1 day
   4. Database Version: PostgreSQL 18
   5. Instance ID: n8n-postgres
   6. Password: <generated>
   7. Region
      1. Single
      2. 
   8. High Availability: Disable
2. Cloud Run
3. Secret Manager
4. Service Account

Detail Resources
1. Database
   1. Name: n8n
   2. User: n8n-user
   3. Password: [GENERATED_PASSWORD]
2. Service Account
   1. n8n-sa
     - Cloud SQL Client
     - Secret Manager Secret Accessor
3. Secret Manager
   1. n8n-user-password
   2. n8n-encryption-key (to ssh to cloud run)
4. Cloud Run
   1. n8n-container 
      1. image: n8nio/n8n:latest
      2. port: 5678
      3. Cloud SQL Connection: n8n-postgres
      4. Environment: 
         - N8N_PORT: 5678
         - N8N_PROTOCOL: https
         - DB_TYPE: postgresdb
         - DB_POSTGRESDB_HOST: /cloudsql/[N8N_POSTGRES]
         - DB_POSTGRESDB_PORT: 5432
         - DB_POSTGRESDB_DATABASE: n8n
         - DB_POSTGRESDB_USER: n8n-user
         - DB_POSTGRESDB_SCHEMA: public
         - N8N_ENDPOINT_HEALTH: health
      5. Secrets exposed as env variable
         - DB_POSTGRESDB_PASSWORD: n8n-user-password
         - N8N_ENCRYPTION_KEY: n8n-encryption-key
      6. Service Account: n8n-sa
      7. CPU is always allocated, can not scale to 0
   2. Allow public access
   3. No CPU throttling
   4. Autoscale
      1. Minimum: 1
      2. Maximum: 1

API Enable
1. Cloud SQL Admin API
2. Cloud Run Admin API
3. Secret Manager API

Terraform variable default value
1. project_id = "n8n-gcp"
2. region = "us-central1"
3. db_name = "n8n"
4. db_user = "n8n-user"
