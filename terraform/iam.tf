resource "google_service_account" "mongo" {
  account_id   = "mongo-vm-sa"
  display_name = "Mongo VM service account"
}

# INTENTIONAL WEAKNESS: can create and modify VMs project-wide
resource "google_project_iam_member" "mongo_compute_admin" {
  project = var.project_id
  role    = "roles/compute.admin"
  member  = "serviceAccount:${google_service_account.mongo.email}"
}

# Needed for backups, but broader than necessary
resource "google_project_iam_member" "mongo_storage_admin" {
  project = var.project_id
  role    = "roles/storage.admin"
  member  = "serviceAccount:${google_service_account.mongo.email}"
}
