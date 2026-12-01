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
  description = "Namespace to create and deploy the release into."
}

variable "chart_version" {
  type        = string
  description = "Version of the nextjs-version-app chart to deploy."

  validation {
    condition     = can(regex("^\\d+\\.\\d+\\.\\d+$", var.chart_version))
    error_message = "chart_version must be in X.Y.Z form, for example 0.0.1."
  }
}
