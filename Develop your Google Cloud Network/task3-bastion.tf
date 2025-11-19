# Task 3: Create Bastion Host
resource "google_compute_firewall" "bastion_ssh_dev" {
  name    = "bastion-ssh-dev"
  network = google_compute_network.griffin_dev_vpc.name

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }

  source_ranges = ["0.0.0.0/0"]
  target_tags   = ["bastion"]
}

resource "google_compute_firewall" "bastion_ssh_prod" {
  name    = "bastion-ssh-prod"
  network = google_compute_network.griffin_prod_vpc.name

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }

  source_ranges = ["0.0.0.0/0"]
  target_tags   = ["bastion"]
}

resource "google_compute_instance" "bastion" {
  name         = "griffin-bastion"
  machine_type = "e2-medium"
  zone         = var.zone

  boot_disk {
    initialize_params {
      image = "debian-cloud/debian-11"
    }
  }

  network_interface {
    subnetwork = google_compute_subnetwork.griffin_dev_mgmt.id
    access_config {
      // Ephemeral public IP
    }
  }

  network_interface {
    subnetwork = google_compute_subnetwork.griffin_prod_mgmt.id
  }

  tags = ["bastion"]
}
