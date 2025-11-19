resource "google_storage_bucket" "memories_bucket" {
  name     = var.bucket_name
  location = var.region
  force_destroy = true
}

resource "google_pubsub_topic" "memories_topic" {
  name = var.topic_name
}

# Remove IAM binding for previous cloud engineer
resource "google_project_iam_member" "remove_previous_engineer" {
  project = var.project_id
  role    = "roles/viewer"
  member  = "user:${var.previous_engineer_email}"

  # This will remove the binding when you run terraform destroy on this specific resource
  lifecycle {
    prevent_destroy = false
  }
}