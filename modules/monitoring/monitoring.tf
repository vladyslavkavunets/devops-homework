resource "helm_release" "metrics_server" {
  count      = var.install_metrics_server ? 1 : 0
  name       = "metrics-server"
  namespace  = "kube-system"
  repository = "https://kubernetes-sigs.github.io/metrics-server"
  chart      = "metrics-server"
  version    = var.metrics_server_chart_version
  timeout    = 600

  values = [yamlencode({ args = var.metrics_server_args })]
}

resource "helm_release" "prometheus" {
  name             = "prometheus"
  namespace        = var.namespace
  create_namespace = true
  repository       = "https://prometheus-community.github.io/helm-charts"
  chart            = "prometheus"
  version          = var.prometheus_chart_version
  timeout          = 900

  values = [
    templatefile("${path.module}/prometheus-values.yaml", {
      persistence_enabled = var.persistence_enabled
      host_root_mount     = var.host_root_mount
    })
  ]
}

resource "helm_release" "grafana" {
  name       = "grafana"
  namespace  = var.namespace
  repository = "https://grafana-community.github.io/helm-charts"
  chart      = "grafana"
  version    = var.grafana_chart_version
  timeout    = 900

  values = [
    templatefile("${path.module}/grafana-values.yaml", {
      persistence_enabled = var.persistence_enabled
    }),
    yamlencode({
      dashboards = {
        default = {
          django-app = { json = file("${path.module}/dashboard.json") }
        }
      }
    }),
  ]

  depends_on = [helm_release.prometheus]
}

data "kubernetes_secret_v1" "grafana" {
  metadata {
    name      = "grafana"
    namespace = var.namespace
  }

  depends_on = [helm_release.grafana]
}
