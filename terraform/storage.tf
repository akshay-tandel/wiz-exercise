resource "google_storage_bucket" "backup" {
  name                        = "${var.project_id}-mongo-backups"
  location                    = var.region
  uniform_bucket_level_access = true
  public_access_prevention    = "inherited"
  force_destroy               = true
}

# INTENTIONAL WEAKNESS: anyone on the internet can list and download backups
resource "google_storage_bucket_iam_member" "public_read" {
  bucket = google_storage_bucket.backup.name
  role   = "roles/storage.objectViewer"
  member = "allUsers"
}
