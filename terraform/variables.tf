variable "do_token" {
description = "DigitalOcean API token"
type = string
sensitive = true
}

variable "region" {
description = "DigitalOcean region"
type = string
default = "lon1"
}

variable "cluster_name" {
description = "Kubernetes cluster name"
type = string
default = "cozaik-cluster"
}

variable "kubernetes_version" {
description = "DOKS Kubernetes version"
type = string
default = "1.29"
}

variable "edge_node_size" {
description = "Droplet size for edge nodes"
type = string
default = "s-1vcpu-1gb"
}

variable "mid_node_size" {
description = "Droplet size for mid nodes"
type = string
default = "s-2vcpu-4gb"
}

variable "cloud_node_size" {
description = "Droplet size for cloud nodes"
type = string
default = "s-4vcpu-8gb"
}

variable "edge_node_count" {
description = "Number of edge nodes"
type = number
default = 3
}

variable "mid_node_count" {
description = "Number of mid nodes"
type = number
default = 3
}

variable "cloud_node_count" {
description = "Number of cloud nodes"
type = number
default = 3
}
