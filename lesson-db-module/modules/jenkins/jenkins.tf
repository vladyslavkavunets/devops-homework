resource "kubernetes_namespace_v1" "jenkins" {
  metadata {
    name = var.namespace
  }
}

resource "kubernetes_secret_v1" "github" {
  metadata {
    name      = "github"
    namespace = kubernetes_namespace_v1.jenkins.metadata[0].name
  }

  data = {
    token = var.github_token
  }
}

resource "helm_release" "jenkins" {
  name       = "jenkins"
  namespace  = kubernetes_namespace_v1.jenkins.metadata[0].name
  repository = "https://charts.jenkins.io"
  chart      = "jenkins"
  version    = var.chart_version
  timeout    = 1200

  values = [
    templatefile("${path.module}/values.yaml", {
      service_type          = var.service_type
      service_port          = var.service_port
      github_username       = var.github_username
      app_repo_url          = var.app_repo_url
      app_repo_branch       = var.app_repo_branch
      jenkinsfile_path      = var.jenkinsfile_path
      gitops_repo           = var.gitops_repo
      image_push_repository = var.image_push_repository
      image_pull_repository = var.image_pull_repository
      kaniko_extra_args     = var.kaniko_extra_args
      agent_annotations     = { for arn in compact([var.agent_role_arn]) : "eks.amazonaws.com/role-arn" => arn }
    })
  ]

  depends_on = [kubernetes_secret_v1.github]
}

data "kubernetes_secret_v1" "jenkins" {
  metadata {
    name      = "jenkins"
    namespace = var.namespace
  }

  depends_on = [helm_release.jenkins]
}
