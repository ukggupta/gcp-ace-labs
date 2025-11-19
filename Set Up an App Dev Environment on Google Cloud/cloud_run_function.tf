# Get project number
data "google_project" "project" {
  project_id = var.project_id
}

# Enable required APIs
resource "google_project_service" "cloudfunctions" {
  project            = var.project_id
  service            = "cloudfunctions.googleapis.com"
  disable_on_destroy = false
}

resource "google_project_service" "cloudbuild" {
  project            = var.project_id
  service            = "cloudbuild.googleapis.com"
  disable_on_destroy = false
}

resource "google_project_service" "artifactregistry" {
  project            = var.project_id
  service            = "artifactregistry.googleapis.com"
  disable_on_destroy = false
}

resource "google_project_service" "run" {
  project            = var.project_id
  service            = "run.googleapis.com"
  disable_on_destroy = false
}

resource "google_project_service" "eventarc" {
  project            = var.project_id
  service            = "eventarc.googleapis.com"
  disable_on_destroy = false
}

resource "google_project_service" "pubsub" {
  project            = var.project_id
  service            = "pubsub.googleapis.com"
  disable_on_destroy = false
}

resource "google_project_service" "storage" {
  project            = var.project_id
  service            = "storage.googleapis.com"
  disable_on_destroy = false
}

# Wait for service accounts to be created after API enablement
resource "time_sleep" "wait_for_service_accounts" {
  depends_on = [
    google_project_service.storage,
    google_project_service.eventarc,
    google_project_service.pubsub
  ]

  create_duration = "60s"
}

# Get the GCS service account
data "google_storage_project_service_account" "gcs_account" {
  project = var.project_id
}

# Grant GCS service account permission to publish to Pub/Sub topics
resource "google_project_iam_member" "gcs_pubsub_publisher" {
  project = var.project_id
  role    = "roles/pubsub.publisher"
  member  = "serviceAccount:${data.google_storage_project_service_account.gcs_account.email_address}"

  depends_on = [
    google_project_service.pubsub,
    google_project_service.storage,
    time_sleep.wait_for_service_accounts
  ]
}

# Service account for Cloud Run Function
resource "google_service_account" "function_sa" {
  account_id   = "gcf-thumbnail-generator"
  display_name = "Cloud Function Thumbnail Generator Service Account"
  project      = var.project_id
}

# Grant permissions to the function service account
resource "google_project_iam_member" "function_sa_storage" {
  project = var.project_id
  role    = "roles/storage.objectAdmin"
  member  = "serviceAccount:${google_service_account.function_sa.email}"
}

resource "google_project_iam_member" "function_sa_pubsub" {
  project = var.project_id
  role    = "roles/pubsub.publisher"
  member  = "serviceAccount:${google_service_account.function_sa.email}"
}

resource "google_project_iam_member" "eventarc_event_receiver" {
  project = var.project_id
  role    = "roles/eventarc.eventReceiver"
  member  = "serviceAccount:${google_service_account.function_sa.email}"
}

resource "google_project_iam_member" "run_invoker" {
  project = var.project_id
  role    = "roles/run.invoker"
  member  = "serviceAccount:${google_service_account.function_sa.email}"
}

# Grant Pub/Sub Publisher role to the GCS service account
resource "google_project_iam_member" "gcs_pubsub_publishing" {
  project = var.project_id
  role    = "roles/pubsub.publisher"
  member  = "serviceAccount:service-${data.google_project.project.number}@gs-project-accounts.iam.gserviceaccount.com"

  depends_on = [
    google_project_service.pubsub,
    google_project_service.storage,
    time_sleep.wait_for_service_accounts
  ]
}

# Grant permissions to Eventarc service agent
resource "google_project_iam_member" "eventarc_service_agent" {
  project = var.project_id
  role    = "roles/eventarc.eventReceiver"
  member  = "serviceAccount:service-${data.google_project.project.number}@gcp-sa-eventarc.iam.gserviceaccount.com"

  depends_on = [
    google_project_service.eventarc,
    time_sleep.wait_for_service_accounts
  ]
}

# Grant Cloud Run Invoker role to Eventarc
resource "google_project_iam_member" "eventarc_run_invoker" {
  project = var.project_id
  role    = "roles/run.invoker"
  member  = "serviceAccount:service-${data.google_project.project.number}@gcp-sa-eventarc.iam.gserviceaccount.com"

  depends_on = [
    google_project_service.eventarc,
    time_sleep.wait_for_service_accounts
  ]
}

# Create a zip file with the function code
data "archive_file" "function_source" {
  type        = "zip"
  output_path = "${path.module}/function-source.zip"

  source {
    content  = file("${path.module}/function-src/index.js")
    filename = "index.js"
  }

  source {
    content  = file("${path.module}/function-src/package.json")
    filename = "package.json"
  }
}

# Upload function source code to Cloud Storage
resource "google_storage_bucket" "function_bucket" {
  name     = "${var.project_id}-gcf-source"
  location = var.region
  project  = var.project_id

  uniform_bucket_level_access = true

  depends_on = [google_project_service.storage]
}

resource "google_storage_bucket_object" "function_source" {
  name   = "function-source-${data.archive_file.function_source.output_md5}.zip"
  bucket = google_storage_bucket.function_bucket.name
  source = data.archive_file.function_source.output_path
}

# Reference to existing storage bucket for memories
data "google_storage_bucket" "memories_bucket" {
  name = var.bucket_name
}

# Reference to existing Pub/Sub topic
data "google_pubsub_topic" "memories_topic" {
  name = "topic-memories-547"
}

# Cloud Run Function (2nd gen)
resource "google_cloudfunctions2_function" "thumbnail_generator" {
  name     = var.function_name
  location = var.region
  project  = var.project_id

  build_config {
    runtime     = "nodejs22"
    entry_point = var.function_name

    source {
      storage_source {
        bucket = google_storage_bucket.function_bucket.name
        object = google_storage_bucket_object.function_source.name
      }
    }
  }

  service_config {
    max_instance_count    = 3
    min_instance_count    = 0
    available_memory      = "256Mi"
    timeout_seconds       = 60
    service_account_email = google_service_account.function_sa.email

    environment_variables = {
      LOG_EXECUTION_ID = "true"
    }
  }

  event_trigger {
    trigger_region        = var.region
    event_type            = "google.cloud.storage.object.v1.finalized"
    retry_policy          = "RETRY_POLICY_RETRY"
    service_account_email = google_service_account.function_sa.email

    event_filters {
      attribute = "bucket"
      value     = data.google_storage_bucket.memories_bucket.name
    }
  }

  depends_on = [
    google_project_service.cloudfunctions,
    google_project_service.cloudbuild,
    google_project_service.artifactregistry,
    google_project_service.run,
    google_project_service.eventarc,
    google_project_iam_member.function_sa_storage,
    google_project_iam_member.function_sa_pubsub,
    google_project_iam_member.eventarc_event_receiver,
    google_project_iam_member.run_invoker,
    google_project_iam_member.gcs_pubsub_publishing,
    google_project_iam_member.eventarc_service_agent,
    google_project_iam_member.eventarc_run_invoker,
  ]
}