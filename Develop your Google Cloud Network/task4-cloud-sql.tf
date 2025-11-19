# Task 4: Create Cloud SQL Instance
resource "google_sql_database_instance" "griffin_dev_db" {
  name             = "griffin-dev-db"
  database_version = "MYSQL_8_0"
  region           = var.region

  settings {
    tier = "db-n1-standard-1"

    ip_configuration {
      authorized_networks {
        name  = "all"
        value = "0.0.0.0/0"
      }
    }
  }

  deletion_protection = false
}

resource "google_sql_database" "wordpress" {
  name     = "wordpress"
  instance = google_sql_database_instance.griffin_dev_db.name
}

resource "google_sql_user" "wp_user" {
  name     = "wp_user"
  instance = google_sql_database_instance.griffin_dev_db.name
  host     = "%"
  password = "stormwind_rules"
}