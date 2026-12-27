resource "helm_release" "argo_cd" {
  name             = "argocd"
  namespace        = var.namespace
  create_namespace = true
  repository       = "https://argoproj.github.io/argo-helm"
  chart            = "argo-cd"
  version          = var.chart_version
  timeout          = 900

  values = [
    templatefile("${path.module}/values.yaml", {
      service_type       = var.service_type
      service_http_port  = var.service_http_port
      service_https_port = var.service_https_port
    })
  ]
}

resource "helm_release" "apps" {
  name      = "argocd-apps"
  namespace = var.namespace
  chart     = "${path.module}/charts"

  values = [
    yamlencode({
      repositories = [
        {
          name = "gitops"
          url  = var.gitops_repo_url
        }
      ]
      applications = [
        {
          name           = var.app_name
          namespace      = var.app_namespace
          repoURL        = var.gitops_repo_url
          targetRevision = var.gitops_branch
          path           = var.gitops_chart_path
        }
      ]
    })
  ]

  depends_on = [helm_release.argo_cd]
}

data "kubernetes_secret_v1" "admin" {
  metadata {
    name      = "argocd-initial-admin-secret"
    namespace = var.namespace
  }

  depends_on = [helm_release.argo_cd]
}
