resource "google_service_account" "cloudrun_sa" {
  account_id   = "cloudrun-sa"
  display_name = "Service Account for Cloud Run"
  description  = "Minimal SA for Cloud Run service"
}

resource "google_project_iam_member" "cloudrun_roles" {
  for_each = toset([
    "roles/run.admin",
    "roles/iam.serviceAccountUser",
    "roles/cloudsql.client",
    "roles/storage.objectViewer"
  ])

  project = var.project_id
  role    = each.value
  member  = "serviceAccount:${google_service_account.cloudrun_sa.email}"
}

output "cloudrun_sa_email" {
  value = google_service_account.cloudrun_sa.email
}

output "cloudrun_sa_name" {
  value = google_service_account.cloudrun_sa.name
}
