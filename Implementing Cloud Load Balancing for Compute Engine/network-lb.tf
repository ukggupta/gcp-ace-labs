# Network Load Balancer Configuration

# Reserve Static IP
resource "google_compute_address" "network_lb_ip" {
  name   = "network-lb-ip-1"
  region = var.region
}

# Create Target Pool
resource "google_compute_target_pool" "network_lb_target_pool" {
  name   = "www-pool"
  region = var.region

  instances = [
    for instance in google_compute_instance.web_servers :
    "${var.zone}/${instance.name}"
  ]

  health_checks = [
    google_compute_http_health_check.network_lb_health_check.name
  ]
}

# Create Health Check
resource "google_compute_http_health_check" "network_lb_health_check" {
  name               = "network-lb-health-check"
  request_path       = "/"
  check_interval_sec = 1
  timeout_sec        = 1
}

# Create Forwarding Rule
resource "google_compute_forwarding_rule" "network_lb_forwarding_rule" {
  name       = "www-forwarding-rule"
  region     = var.region
  port_range = "80"
  ip_address = google_compute_address.network_lb_ip.address
  target     = google_compute_target_pool.network_lb_target_pool.id
}