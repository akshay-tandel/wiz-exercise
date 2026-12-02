resource "google_compute_network" "vpc" {
  name                    = "wiz-vpc"
  auto_create_subnetworks = false
}

resource "google_compute_subnetwork" "public" {
  name          = "public-subnet"
  ip_cidr_range = "10.0.1.0/24"
  region        = var.region
  network       = google_compute_network.vpc.id
}

resource "google_compute_subnetwork" "private" {
  name                     = "private-subnet"
  ip_cidr_range            = "10.0.2.0/24"
  region                   = var.region
  network                  = google_compute_network.vpc.id
  private_ip_google_access = true

  secondary_ip_range {
    range_name    = "pods"
    ip_cidr_range = "10.10.0.0/16"
  }
  secondary_ip_range {
    range_name    = "services"
    ip_cidr_range = "10.20.0.0/20"
  }
  log_config {
    aggregation_interval = "INTERVAL_5_SEC"
    flow_sampling        = 0.5
  }
}

resource "google_compute_router" "router" {
  name    = "wiz-router"
  region  = var.region
  network = google_compute_network.vpc.id
}

resource "google_compute_router_nat" "nat" {
  name                               = "wiz-nat"
  router                             = google_compute_router.router.name
  region                             = var.region
  nat_ip_allocate_option             = "AUTO_ONLY"
  source_subnetwork_ip_ranges_to_nat = "ALL_SUBNETWORKS_ALL_IP_RANGES"
}

# INTENTIONAL WEAKNESS: SSH open to the internet
resource "google_compute_firewall" "ssh_world" {
  name          = "allow-ssh-world"
  network       = google_compute_network.vpc.name
  source_ranges = ["0.0.0.0/0"]
  target_tags   = ["mongo"]
  allow {
    protocol = "tcp"
    ports    = ["22"]
  }
}

# MongoDB reachable only from the Kubernetes nodes and pods
resource "google_compute_firewall" "mongo_from_gke" {
  name          = "allow-mongo-from-gke"
  network       = google_compute_network.vpc.name
  source_ranges = ["10.0.2.0/24", "10.10.0.0/16"]
  target_tags   = ["mongo"]
  allow {
    protocol = "tcp"
    ports    = ["27017"]
  }
}

# Google load balancer health checks to pods and nodes
resource "google_compute_firewall" "lb_health_checks" {
  name          = "allow-lb-health-checks"
  network       = google_compute_network.vpc.name
  source_ranges = ["130.211.0.0/22", "35.191.0.0/16"]
  allow {
    protocol = "tcp"
    ports    = ["80", "8080"]
  }
}
