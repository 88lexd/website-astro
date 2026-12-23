output "alert_policy_id" {
  description = "The ID of the Kubernetes resource alert policy"
  value       = newrelic_alert_policy.k8s_resources.id
}

output "alert_workflow_id" {
  description = "The ID of the email notification workflow for Kubernetes alerts"
  value       = newrelic_workflow.k8s_alerts.id
}


