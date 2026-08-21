# ── Kubernetes Cluster ────────────────────────────────────────────────────────
resource "digitalocean_kubernetes_cluster" "cozaik" {
  name    = var.cluster_name
  region  = var.region
  version = var.kubernetes_version

  # Edge node pool — low power, 1 vCPU, 1GB RAM
  # Matches edge0, edge1, edge2 from the manual cluster
  node_pool {
    name       = "edge-pool"
    size       = var.edge_node_size
    node_count = var.edge_node_count
    labels = {
      tier = "edge"
    }
    tags = ["cozaik", "edge"]
  }

  tags = ["cozaik"]
}

# ── Mid node pool ─────────────────────────────────────────────────────────────
# Matches mid0, mid1, mid2 from the manual cluster
resource "digitalocean_kubernetes_node_pool" "mid" {
  cluster_id = digitalocean_kubernetes_cluster.cozaik.id
  name       = "mid-pool"
  size       = var.mid_node_size
  node_count = var.mid_node_count
  labels = {
    tier = "mid"
  }
  tags = ["cozaik", "mid"]
}

# ── Cloud node pool ───────────────────────────────────────────────────────────
# Matches cloud0, cloud1, cloud2 from the manual cluster
resource "digitalocean_kubernetes_node_pool" "cloud" {
  cluster_id = digitalocean_kubernetes_cluster.cozaik.id
  name       = "cloud-pool"
  size       = var.cloud_node_size
  node_count = var.cloud_node_count
  labels = {
    tier = "cloud"
  }
  tags = ["cozaik", "cloud"]
}

# ── Container Registry ────────────────────────────────────────────────────────
# Stores the built Docker images so Kubernetes can pull them
resource "digitalocean_container_registry" "cozaik" {
  name                   = "cozaik-registry"
  subscription_tier_slug = "basic"
  region                 = var.region
}

# ── Registry credentials for Kubernetes ──────────────────────────────────────
resource "digitalocean_container_registry_docker_credentials" "cozaik" {
  registry_name = digitalocean_container_registry.cozaik.name
}

resource "kubernetes_secret" "registry_credentials" {
  metadata {
    name      = "registry-credentials"
    namespace = "cozaik"
  }

  type = "kubernetes.io/dockerconfigjson"

  data = {
    ".dockerconfigjson" = digitalocean_container_registry_docker_credentials.cozaik.docker_credentials
  }

  depends_on = [
    digitalocean_kubernetes_cluster.cozaik,
    kubernetes_namespace.cozaik
  ]
}

# ── Namespace ─────────────────────────────────────────────────────────────────
resource "kubernetes_namespace" "cozaik" {
  metadata {
    name = "cozaik"
    labels = {
      project = "cozaik"
    }
  }

  depends_on = [
    digitalocean_kubernetes_cluster.cozaik
  ]
}

# ── Firewall ──────────────────────────────────────────────────────────────────
# Allow UDP traffic between nodes for token passing
resource "digitalocean_firewall" "cozaik" {
  name = "cozaik-firewall"
  tags = ["cozaik"]

  # Allow RTM UDP port from ensemble nodes
  inbound_rule {
    protocol         = "udp"
    port_range       = "9000"
    source_tags      = ["cozaik"]
  }

  # Allow ensemble UDP port from all cozaik nodes
  inbound_rule {
    protocol         = "udp"
    port_range       = "9001"
    source_tags      = ["cozaik"]
  }

  # Allow Prometheus scraping between nodes
  inbound_rule {
    protocol         = "tcp"
    port_range       = "9090-9091"
    source_tags      = ["cozaik"]
  }

  # Allow all outbound
  outbound_rule {
    protocol              = "tcp"
    port_range            = "all"
    destination_addresses = ["0.0.0.0/0", "::/0"]
  }

  outbound_rule {
    protocol              = "udp"
    port_range            = "all"
    destination_addresses = ["0.0.0.0/0", "::/0"]
  }
}
