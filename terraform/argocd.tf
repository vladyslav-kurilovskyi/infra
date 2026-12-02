resource "helm_release" "argo_cd" {
  name             = "argo-cd"
  repository       = "https://argoproj.github.io/argo-helm"
  chart            = "argo-cd"
  version          = "10.20.4"
  namespace        = "argocd"
  create_namespace = true

  values = [yamlencode({
    fullnameOverride = "argocd"
    configs = {
      cm = {
        # Without zero jitter the chart adds up to 60s on top of the interval, so a commit could
        # wait well beyond the 30s the release flow promises.
        "timeout.reconciliation"        = "30s"
        "timeout.reconciliation.jitter" = "0s"
      }
    }
    dex = {
      enabled = false
    }
    # On WSL2 traffic NATed from pod networks never leaves the host, so the repo server, the only
    # component that fetches from GitHub and GHCR, uses the host network. Ports are moved off
    # 8081/8084 to keep them free for local port-forwards; the Service still exposes 8081.
    repoServer = {
      hostNetwork = true
      dnsPolicy   = "ClusterFirstWithHostNet"
      containerPorts = {
        server  = 18081
        metrics = 18084
      }
    }
  })]

  wait    = true
  timeout = 600
}

# Argo CD needs a repository entry with enableOCI to pull a Helm chart from a scheme-less
# registry URL. The packages are public, so no credentials are stored.
resource "kubernetes_secret_v1" "ghcr_charts" {
  metadata {
    name      = "ghcr-charts"
    namespace = helm_release.argo_cd.namespace
    labels = {
      "argocd.argoproj.io/secret-type" = "repository"
    }
  }

  data = {
    name      = "ghcr-charts"
    type      = "helm"
    url       = "ghcr.io/vladyslav-kurilovskyi/charts"
    enableOCI = "true"
  }
}

# A Helm release renders the Application at apply time; kubernetes_manifest would need the
# Application CRD to exist during plan, which fails on a fresh cluster.
resource "helm_release" "root_app" {
  name       = "root-app"
  repository = "https://argoproj.github.io/argo-helm"
  chart      = "argocd-apps"
  version    = "2.0.10"
  namespace  = helm_release.argo_cd.namespace

  values = [yamlencode({
    applications = {
      root = {
        namespace  = "argocd"
        project    = "default"
        finalizers = ["resources-finalizer.argocd.argoproj.io"]
        source = {
          repoURL        = "https://github.com/vladyslav-kurilovskyi/infra.git"
          targetRevision = "main"
          path           = "apps/dev"
        }
        destination = {
          server    = "https://kubernetes.default.svc"
          namespace = "argocd"
        }
        syncPolicy = {
          automated = {
            prune    = true
            selfHeal = true
          }
        }
      }
    }
  })]

  depends_on = [helm_release.argo_cd, kubernetes_secret_v1.ghcr_charts]
}
