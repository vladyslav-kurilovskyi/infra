resource "kubernetes_namespace_v1" "dev" {
  metadata {
    name = var.namespace
  }
}

resource "helm_release" "nextjs_version_app" {
  name       = "web"
  repository = "oci://ghcr.io/vladyslav-kurilovskyi/charts"
  chart      = "nextjs-version-app"
  version    = var.chart_version
  namespace  = kubernetes_namespace_v1.dev.metadata[0].name

  set = [
    {
      name  = "ingress.enabled"
      value = "true"
    },
    {
      name  = "ingress.className"
      value = "traefik"
    },
    {
      name  = "ingress.path"
      value = "/"
    },
  ]

  wait    = true
  atomic  = true
  timeout = 180
}

# On WSL2, localhost does not reach the k3s servicelb; the Traefik LoadBalancer IP does.
data "kubernetes_service_v1" "traefik" {
  metadata {
    name      = "traefik"
    namespace = "kube-system"
  }
}
