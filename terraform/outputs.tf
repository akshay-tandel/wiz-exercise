output "mongo_internal_ip" {
  value = google_compute_instance.mongo.network_interface[0].network_ip
}
output "mongo_public_ip" {
  value = google_compute_instance.mongo.network_interface[0].access_config[0].nat_ip
}
output "backup_bucket" {
  value = google_storage_bucket.backup.name
}
output "db_password" {
  value     = random_password.db.result
  sensitive = true
}
