# HTTP Load Balancer Configuration

# Instance Template
resource "google_compute_instance_template" "lb_instance_template" {
  name         = "lb-backend-template"
  machine_type = "e2-medium"

  disk {
    source_image = "debian-cloud/debian-12"
    auto_delete  = true
    boot         = true
  }

  network_interface {
    network = "default"
    access_config {
      // Ephemeral IP
    }
  }

  tags = ["allow-health-check"]

  metadata_startup_script = <<-EOF
    #!/bin/bash
    apt-get update
    apt-get install -y apache2
    systemctl restart apache2 || service apache2 restart
    echo "<h3>Web Server: $(hostname)</h3>" | tee /var/www/html/index.html
  EOF
}

# Fixed instance template (ensures fresh template and correct startup behavior)
resource "google_compute_instance_template" "lb_instance_template_fixed" {
  name         = "lb-backend-template-fixed"
  machine_type = "e2-medium"

  disk {
    source_image = "debian-cloud/debian-12"
    auto_delete  = true
    boot         = true
  }

  network_interface {
    network = "default"
    access_config {}
  }

  tags = ["allow-health-check"]

  metadata_startup_script = <<-EOF
    #!/bin/bash
    set -e
    apt-get update
    apt-get install -y apache2
    systemctl enable apache2
    systemctl restart apache2
    echo "<h3>Web Server: $(hostname)</h3>" | tee /var/www/html/index.html
  EOF
}

# Managed Instance Group
resource "google_compute_instance_group_manager" "lb_instance_group" {
  name = "lb-backend-group"
  zone = var.zone

  version {
    instance_template = google_compute_instance_template.lb_instance_template_fixed.id
  }

  base_instance_name = "lb-backend"
  target_size        = 2  # You can adjust the number of instances

  named_port {
    name = "http"
    port = 80
  }
}

# Health Check
resource "google_compute_health_check" "http_health_check" {
  name = "http-basic-check"

  http_health_check {
    port         = 80
    request_path = "/"
  }

  check_interval_sec  = 10
  timeout_sec         = 5
  healthy_threshold   = 2
  unhealthy_threshold = 3
}

# Firewall rule for health checks
resource "google_compute_firewall" "fw_allow_health_check" {
  name    = "fw-allow-health-check"
  network = "default"

  allow {
    protocol = "tcp"
    ports    = ["80"]
  }

  source_ranges = ["130.211.0.0/22", "35.191.0.0/16"]
  target_tags   = ["allow-health-check"]
}

# Backend Service
resource "google_compute_backend_service" "backend_service" {
  name                  = "web-backend-service"
  port_name            = "http"
  protocol             = "HTTP"
  timeout_sec          = 30
  load_balancing_scheme = "EXTERNAL"

  health_checks = [google_compute_health_check.http_health_check.id]

  backend {
    group           = google_compute_instance_group_manager.lb_instance_group.instance_group
    balancing_mode  = "UTILIZATION"
    capacity_scaler = 1.0
  }
}

# URL Map
resource "google_compute_url_map" "url_map" {
  name            = "web-map-http"
  default_service = google_compute_backend_service.backend_service.id
}

# HTTP Proxy
resource "google_compute_target_http_proxy" "http_proxy" {
  name    = "http-lb-proxy"
  url_map = google_compute_url_map.url_map.id
}

# Create global static IP address
resource "google_compute_global_address" "lb_ipv4" {
  name = "lb-ipv4-1"
}

# Global Forwarding Rule
resource "google_compute_global_forwarding_rule" "forwarding_rule" {
  name       = "http-content-rule"
  target     = google_compute_target_http_proxy.http_proxy.id
  port_range = "80"
  ip_address = google_compute_global_address.lb_ipv4.address  # Use the global static IP
}

# Output the IP addresses
output "network_load_balancer_ip" {
  value = google_compute_address.network_lb_ip.address
}

output "http_load_balancer_ip" {
  value = google_compute_global_forwarding_rule.forwarding_rule.ip_address
}