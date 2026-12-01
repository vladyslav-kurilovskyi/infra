output "namespace" {
  description = "Namespace the app is deployed into."
  value       = kubernetes_namespace_v1.dev.metadata[0].name
}

output "release_name" {
  description = "Helm release name."
  value       = helm_release.nextjs_version_app.name
}

output "chart_version" {
  description = "Chart version currently deployed."
  value       = helm_release.nextjs_version_app.metadata.version
}

output "app_url" {
  description = "Base URL of the app through the Traefik ingress."
  value       = "http://${data.kubernetes_service_v1.traefik.status[0].load_balancer[0].ingress[0].ip}"
}
