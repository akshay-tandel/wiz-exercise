resource "google_artifact_registry_repository" "apps" {
  location      = var.region
  repository_id = "apps"
  format        = "DOCKER"
}

resource "google_container_cluster" "gke" {
  name                     = "wiz-gke"
  location                 = "${var.region}-a"
  network                  = google_compute_network.vpc.id
  subnetwork               = google_compute_subnetwork.private.id
  remove_default_node_pool = true
  initial_node_count       = 1
  deletion_protection      = false
  binary_authorization {
    evaluation_mode = "PROJECT_SINGLETON_POLICY_ENFORCE"
  }

  ip_allocation_policy {
    cluster_secondary_range_name  = "pods"
    services_secondary_range_name = "services"
  }

  private_cluster_config {
    enable_private_nodes    = true
    enable_private_endpoint = false
    master_ipv4_cidr_block  = "172.16.0.0/28"
  }

  # Lab setting: control plane reachable from anywhere (noted as a weakness)
  master_authorized_networks_config {
    cidr_blocks {
      cidr_block   = "0.0.0.0/0"
      display_name = "lab-open"
    }
  }
}

resource "google_container_node_pool" "pool" {
  name       = "wiz-pool"
  cluster    = google_container_cluster.gke.id
  location   = "${var.region}-a"
  node_count = 2

  node_config {
    machine_type = "e2-standard-2"
    disk_size_gb = 50
    oauth_scopes = ["https://www.googleapis.com/auth/cloud-platform"]
  }
}
