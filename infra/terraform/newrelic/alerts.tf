resource "newrelic_alert_policy" "k8s_resources" {
  name                = "Kubernetes Node & Pod Resource Alerts"
  incident_preference = "PER_CONDITION_AND_TARGET"
}

# -----------------------------------------------------------------------------
# Node Alert Conditions
# -----------------------------------------------------------------------------

resource "newrelic_nrql_alert_condition" "node_cpu_high" {
  policy_id                      = newrelic_alert_policy.k8s_resources.id
  type                           = "static"
  name                           = "K8s Node High CPU Usage"
  description                    = "Alert when a Kubernetes node sustains high CPU usage (k8s.node.cpu.usage) or stops reporting metrics."
  enabled                        = true
  violation_time_limit_seconds   = 86400
  fill_option                    = "none"
  aggregation_window             = 60
  aggregation_method             = "event_flow"
  aggregation_delay              = 120
  expiration_duration            = 300
  open_violation_on_expiration   = true
  close_violations_on_expiration = false
  slide_by                       = 30

  nrql {
    query = "SELECT average(`k8s.node.cpu.usage`) FROM Metric WHERE `k8s.node.cpu.usage` IS NOT NULL FACET `k8s.node.name`"
  }

  warning {
    operator              = "above"
    threshold             = var.node_cpu_warning_threshold
    threshold_duration    = 300
    threshold_occurrences = "ALL"
  }

  critical {
    operator              = "above"
    threshold             = var.node_cpu_critical_threshold
    threshold_duration    = 300
    threshold_occurrences = "ALL"
  }
}

resource "newrelic_nrql_alert_condition" "node_memory_high" {
  policy_id                    = newrelic_alert_policy.k8s_resources.id
  type                         = "static"
  name                         = "K8s Node High Memory Usage"
  description                  = "Alert when a Kubernetes node sustains high memory usage (k8s.node.memory.usage)."
  enabled                      = true
  violation_time_limit_seconds = 86400
  fill_option                  = "none"
  aggregation_window           = 60
  aggregation_method           = "event_flow"
  aggregation_delay            = 120
  slide_by                     = 30

  nrql {
    query = "SELECT average(`k8s.node.memory.usage`) FROM Metric WHERE `k8s.node.memory.usage` IS NOT NULL FACET `k8s.node.name`"
  }

  warning {
    operator              = "above"
    threshold             = var.node_memory_warning_bytes
    threshold_duration    = 300
    threshold_occurrences = "ALL"
  }

  critical {
    operator              = "above"
    threshold             = var.node_memory_critical_bytes
    threshold_duration    = 300
    threshold_occurrences = "ALL"
  }
}

# -----------------------------------------------------------------------------
# Pod Alert Conditions
# -----------------------------------------------------------------------------

resource "newrelic_nrql_alert_condition" "pod_cpu_high" {
  policy_id                    = newrelic_alert_policy.k8s_resources.id
  type                         = "static"
  name                         = "K8s Pod High CPU Usage"
  description                  = "Alert when a Kubernetes pod sustains high CPU usage (k8s.pod.cpu.usage)."
  enabled                      = true
  violation_time_limit_seconds = 86400
  fill_option                  = "none"
  aggregation_window           = 60
  aggregation_method           = "event_flow"
  aggregation_delay            = 120
  slide_by                     = 30

  nrql {
    query = "SELECT average(`k8s.pod.cpu.usage`) FROM Metric WHERE `k8s.pod.cpu.usage` IS NOT NULL FACET `k8s.node.name`, `k8s.pod.name`"
  }

  warning {
    operator              = "above"
    threshold             = var.pod_cpu_warning_threshold
    threshold_duration    = 300
    threshold_occurrences = "ALL"
  }

  critical {
    operator              = "above"
    threshold             = var.pod_cpu_critical_threshold
    threshold_duration    = 300
    threshold_occurrences = "ALL"
  }
}

resource "newrelic_nrql_alert_condition" "pod_memory_high" {
  policy_id                    = newrelic_alert_policy.k8s_resources.id
  type                         = "static"
  name                         = "K8s Pod High Memory Usage"
  description                  = "Alert when a Kubernetes pod sustains high memory usage (k8s.pod.memory.usage)."
  enabled                      = true
  violation_time_limit_seconds = 86400
  fill_option                  = "none"
  aggregation_window           = 60
  aggregation_method           = "event_flow"
  aggregation_delay            = 120
  slide_by                     = 30

  nrql {
    query = "SELECT max(`k8s.pod.memory.usage`) FROM Metric WHERE `k8s.pod.memory.usage` IS NOT NULL AND `k8s.pod.name` NOT LIKE 'kube-apiserver%' FACET `k8s.node.name`, `k8s.pod.name`"
  }

  warning {
    operator              = "above"
    threshold             = var.pod_memory_warning_bytes
    threshold_duration    = 300
    threshold_occurrences = "ALL"
  }

  critical {
    operator              = "above"
    threshold             = var.pod_memory_critical_bytes
    threshold_duration    = 300
    threshold_occurrences = "ALL"
  }
}

resource "newrelic_nrql_alert_condition" "apiserver_memory_high" {
  policy_id                    = newrelic_alert_policy.k8s_resources.id
  type                         = "static"
  name                         = "K8s API Server High Memory Usage"
  description                  = "Alert when kube-apiserver sustains unusually high memory usage (k8s.pod.memory.usage)."
  enabled                      = true
  violation_time_limit_seconds = 86400
  fill_option                  = "none"
  aggregation_window           = 60
  aggregation_method           = "event_flow"
  aggregation_delay            = 120
  slide_by                     = 30

  nrql {
    query = "SELECT max(`k8s.pod.memory.usage`) FROM Metric WHERE `k8s.pod.memory.usage` IS NOT NULL AND `k8s.pod.name` LIKE 'kube-apiserver%' FACET `k8s.pod.name`"
  }

  warning {
    operator              = "above"
    threshold             = var.apiserver_memory_warning_bytes
    threshold_duration    = 300
    threshold_occurrences = "ALL"
  }

  critical {
    operator              = "above"
    threshold             = var.apiserver_memory_critical_bytes
    threshold_duration    = 300
    threshold_occurrences = "ALL"
  }
}

# -----------------------------------------------------------------------------
# Email Notification Destination, Channel & Workflow
# -----------------------------------------------------------------------------

resource "newrelic_notification_destination" "email" {
  name = "Alex Email Alerts"
  type = "EMAIL"

  property {
    key   = "email"
    value = var.alert_email
  }
}

resource "newrelic_notification_channel" "email" {
  name           = "Alex Email Channel"
  type           = "EMAIL"
  destination_id = newrelic_notification_destination.email.id
  product        = "IINT"

  property {
    key   = "subject"
    value = "[New Relic] {{ annotations.title.[0] }}"
  }
}

resource "newrelic_workflow" "k8s_alerts" {
  name                  = "Kubernetes Resource Alerts Workflow"
  muting_rules_handling = "NOTIFY_ALL_ISSUES"

  issues_filter {
    name = "K8s Resource Policy Filter"
    type = "FILTER"

    predicate {
      attribute = "labels.policyIds"
      operator  = "EXACTLY_MATCHES"
      values    = [newrelic_alert_policy.k8s_resources.id]
    }
  }

  destination {
    channel_id = newrelic_notification_channel.email.id
  }
}
