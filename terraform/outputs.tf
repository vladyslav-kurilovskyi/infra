output "namespace" {
  description = "Namespace the app is deployed into."
  value       = kubernetes_namespace_v1.dev.metadata[0].name
}

output "app_url" {
  description = "Base URL of the app through the Traefik ingress."
  value       = "http://${data.kubernetes_service_v1.traefik.status[0].load_balancer[0].ingress[0].ip}"
}

output "argocd_ui" {
  description = "Command to reach the Argo CD UI, then open https://localhost:8081 as admin."
  value       = "kubectl -n ${helm_release.argo_cd.namespace} port-forward svc/argocd-server 8081:443"
}

output "argocd_admin_password" {
  description = "Command that prints the initial Argo CD admin password."
  value       = "kubectl -n ${helm_release.argo_cd.namespace} get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d"
}
