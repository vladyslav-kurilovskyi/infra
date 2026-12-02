variable "kubeconfig_path" {
  type        = string
  description = "Path to the kubeconfig file for the target cluster."
  default     = "~/.kube/config"
}

variable "kube_context" {
  type        = string
  description = "Kubeconfig context to use."
  default     = "default"
}

variable "namespace" {
  type        = string
  description = "Namespace Argo CD deploys the app into."
}
