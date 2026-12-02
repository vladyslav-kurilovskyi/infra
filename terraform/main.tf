resource "kubernetes_namespace_v1" "dev" {
  metadata {
    name = var.namespace
  }
}

# On WSL2, localhost does not reach the k3s servicelb; the Traefik LoadBalancer IP does.
data "kubernetes_service_v1" "traefik" {
  metadata {
    name      = "traefik"
    namespace = "kube-system"
  }
}
