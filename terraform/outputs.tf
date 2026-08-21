output "cluster_endpoint" {
description = "Kubernetes cluster API endpoint"
value = digitalocean_kubernetes_cluster.cozaik.endpoint
sensitive = true
}

output "cluster_id" {
description = "Kubernetes cluster ID"
value = digitalocean_kubernetes_cluster.cozaik.id
}

output "registry_endpoint" {
description = "Container registry endpoint"
value = digitalocean_container_registry.cozaik.server_url
}

output "kubeconfig" {
description = "Kubeconfig for kubectl access"
value = digitalocean_kubernetes_cluster.cozaik.kube_config[0].raw_config
sensitive = true
}

output "node_pools" {
description = "Summary of provisioned node pools"
value = {
edge = "${var.edge_node_count} x ${var.edge_node_size}"
mid = "${var.mid_node_count} x ${var.mid_node_size}"
cloud = "${var.cloud_node_count} x ${var.cloud_node_size}"
}
}
