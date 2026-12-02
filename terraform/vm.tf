resource "random_password" "db" {
  length  = 24
  special = false
}

resource "google_compute_instance" "mongo" {
  name         = "mongo-vm"
  machine_type = "e2-medium"
  zone         = "${var.region}-a"
  tags         = ["mongo"]

  boot_disk {
    initialize_params {
      image = "ubuntu-os-cloud/ubuntu-2004-focal-v20250606"
      size  = 30
    }
  }

  network_interface {
    subnetwork = google_compute_subnetwork.public.id
    network_ip = "10.0.1.10"
    access_config {}
  }

  service_account {
    email  = google_service_account.mongo.email
    scopes = ["cloud-platform"]
  }

  metadata = {
    startup-script = templatefile("${path.module}/../scripts/mongo-startup.sh", {
      db_pass = random_password.db.result
      bucket  = google_storage_bucket.backup.name
    })
  }

  depends_on = [google_storage_bucket_iam_member.public_read]
}
