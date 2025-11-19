# Web Server VMs
resource "google_compute_instance" "web_servers" {
  count        = 3
  name         = "web${count.index + 1}"
  machine_type = "e2-small"
  zone         = var.zone

  tags = ["network-lb-tag"]

  boot_disk {
    initialize_params {
      image = "debian-cloud/debian-12"
    }
  }

  network_interface {
    network = "default"
    access_config {
      // Ephemeral IP
    }
  }

  metadata_startup_script = <<-EOF
    #!/bin/bash
    apt-get update
    apt-get install apache2 -y
    service apache2 restart
    echo "<h3>Web Server: web${count.index + 1}</h3>" | tee /var/www/html/index.html
  EOF
}

# Firewall rule for network load balancer
resource "google_compute_firewall" "www-firewall-network-lb" {
  name    = "www-firewall-network-lb"
  network = "default"

  allow {
    protocol = "tcp"
    ports    = ["80"]
  }

  source_ranges = ["0.0.0.0/0"]
  target_tags   = ["network-lb-tag"]
}