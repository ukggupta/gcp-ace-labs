# Task 8: Create Uptime Check
resource "google_monitoring_uptime_check_config" "wordpress_uptime" {
  display_name = "WordPress Uptime Check"
  timeout      = "10s"
  period       = "60s"

  http_check {
    path         = "/"
    port         = 80
    use_ssl      = false
    validate_ssl = false
  }

  monitored_resource {
    type = "uptime_url"
    labels = {
      project_id = var.project_id
      host       = "136.118.77.194" # Replace with actual LB IP after deployment
    }
  }
}