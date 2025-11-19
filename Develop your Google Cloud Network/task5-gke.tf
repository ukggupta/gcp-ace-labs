# Task 5: Create Kubernetes Cluster
resource "google_container_cluster" "griffin_dev" {
  name     = "griffin-dev"
  location = var.zone

  network    = google_compute_network.griffin_dev_vpc.name
  subnetwork = google_compute_subnetwork.griffin_dev_wp.name

  initial_node_count       = 2
  remove_default_node_pool = false

  node_config {
    machine_type = "e2-standard-4"
    oauth_scopes = [
      "https://www.googleapis.com/auth/cloud-platform"
    ]
  }
}