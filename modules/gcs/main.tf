resource "google_storage_bucket" "app_storage" {
  name                        = "${var.project_id}-${var.environment}-app-storage"
  location                    = var.region
  uniform_bucket_level_access = true
  versioning {
    enabled = true
  }

  lifecycle {
    prevent_destroy = false
  }
}

resource "google_storage_bucket_iam_member" "cloudrun_viewer" {
  bucket = google_storage_bucket.app_storage.name
  role   = "roles/storage.objectViewer"
  member = "serviceAccount:${var.cloudrun_sa_email}"
}
