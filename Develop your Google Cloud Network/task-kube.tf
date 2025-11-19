# Kubernetes provider configuration
#provider "kubernetes" {
#  host                   = "https://${google_container_cluster.griffin_dev.endpoint}"
#  token                  = data.google_client_config.default.access_token
#  cluster_ca_certificate = base64decode(google_container_cluster.griffin_dev.master_auth[0].cluster_ca_certificate)
#}
#
#data "google_client_config" "default" {}
#
## Service account for Cloud SQL Proxy
#resource "google_service_account_key" "cloudsql_proxy" {
#  service_account_id = "cloud-sql-proxy@${var.project_id}.iam.gserviceaccount.com"
#}
#
# Task 6: Kubernetes Secrets and ConfigMap
#resource "kubernetes_secret" "cloudsql_instance_credentials" {
#  metadata {
#    name = "cloudsql-instance-credentials"
#  }
#
#  data = {
#    "key.json" = base64decode(google_service_account_key.cloudsql_proxy.private_key)
#  }
#
#  depends_on = [google_container_cluster.griffin_dev]
#}
#
#resource "kubernetes_secret" "cloudsql_db_credentials" {
#  metadata {
#    name = "cloudsql-db-credentials"
#  }
#
#  data = {
#    username = "wp_user"
#    password = "stormwind_rules"
#  }
#
#  depends_on = [google_container_cluster.griffin_dev]
#}
#
#resource "kubernetes_persistent_volume_claim" "wordpress_volumeclaim" {
#  metadata {
#    name = "wordpress-volumeclaim"
#  }
#
#  spec {
#    access_modes = ["ReadWriteOnce"]
#    resources {
#      requests = {
#        storage = "200Gi"
#      }
#    }
#  }
#
#  depends_on = [google_container_cluster.griffin_dev]
#}