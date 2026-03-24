resource "google_cloud_run_v2_service" "nginx" {
  name                = "${var.environment}-nginx-app"
  location            = var.region
  ingress             = "INGRESS_TRAFFIC_ALL"
  deletion_protection = false

  template {
    service_account = var.service_account_email
    scaling {
      min_instance_count = var.scale_min
      max_instance_count = var.scale_max
    }

    containers {
      image = "nginx:alpine"

      ports {
        container_port = 80
      }
    }
    vpc_access {
      connector = var.vpc_connector_id
      egress    = "ALL_TRAFFIC"
    }
  }
}

resource "google_cloud_run_service_iam_member" "public" {
  location = google_cloud_run_v2_service.nginx.location
  service  = google_cloud_run_v2_service.nginx.name
  role     = "roles/run.invoker"
  member   = "allUsers"
}
