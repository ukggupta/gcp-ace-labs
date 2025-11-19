# Task 9: Grant Editor Access to Additional Engineer
resource "google_project_iam_member" "additional_engineer" {
  project = var.project_id
  role    = "roles/editor"
  member  = "user:${var.additional_engineer_email}"
}