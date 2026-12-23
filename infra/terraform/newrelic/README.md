# New Relic

This directory contains the Terraform IaC to manage New Relic resources, including observability dashboards exported from New Relic.

## Configuration

### Authentication
The New Relic provider authenticates using environment variables:

```bash
export NEW_RELIC_ACCOUNT_ID="your-account-id"
export NEW_RELIC_API_KEY="your-api-key"
export NEW_RELIC_REGION="US" # or EU depending on your account
```

### Terraform Backend
The Terraform state is stored in AWS S3:

```shell
# Authenticate into AWS if needed
export AWS_PROFILE=lexd-admin

# Initialize Terraform backend
terraform init
```

## Dashboard Deployment

The dashboard definition is maintained in `dashboard.json` and provisioned using the `newrelic_one_dashboard_json` resource in `dashboard.tf`.

### Deploying Changes

```bash
terraform plan -out tfplan.out
terraform apply tfplan.out
```

## Alerts

`alerts.tf` provisions a New Relic alert policy (`Kubernetes Node & Pod Resource Alerts`), four NRQL alert conditions mirroring the metrics in `dashboard.json`, and an email notification workflow sending alerts to `alex.dinh@lexdsolutions.com` (configurable via `var.alert_email` in `variables.tf`):

| Condition | Metric | Facet | Warning | Critical | Duration |
|-----------|--------|-------|---------|----------|----------|
| K8s Node High CPU Usage | `k8s.node.cpu.usage` | `k8s.node.name` | > 80 | > 150 | 5 min (+ loss of signal after 5 min) |
| K8s Node High Memory Usage | `k8s.node.memory.usage` | `k8s.node.name` | > 5.5 GiB | > 6.5 GiB | 5 min |
| K8s Pod High CPU Usage | `k8s.pod.cpu.usage` | `k8s.node.name`, `k8s.pod.name` | > 20 | > 35 | 5 min |
| K8s Pod High Memory Usage | `k8s.pod.memory.usage` | `k8s.node.name`, `k8s.pod.name` | > 600 MiB | > 800 MiB | 5 min (excludes `kube-apiserver%`) |
| K8s API Server High Memory Usage | `k8s.pod.memory.usage` | `k8s.pod.name` | > 1.5 GiB | > 2.0 GiB | 5 min (`kube-apiserver%` only) |

All thresholds can be overridden via variables in `variables.tf`. If your OpenTelemetry collector emits `k8s.node.memory.utilization` (0–1 or 0–100%), consider switching the node memory condition to utilization percentage instead of raw bytes.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | > 1.8 |
| <a name="requirement_newrelic"></a> [newrelic](#requirement\_newrelic) | ~> 3 |

## Providers

| Name | Version |
|------|---------|
| <a name="provider_newrelic"></a> [newrelic](#provider\_newrelic) | ~> 3 |

## Modules

No modules.

## Resources

| Name | Type |
|------|------|
| [newrelic_alert_policy.k8s_resources](https://registry.terraform.io/providers/newrelic/newrelic/latest/docs/resources/alert_policy) | resource |
| [newrelic_notification_channel.email](https://registry.terraform.io/providers/newrelic/newrelic/latest/docs/resources/notification_channel) | resource |
| [newrelic_notification_destination.email](https://registry.terraform.io/providers/newrelic/newrelic/latest/docs/resources/notification_destination) | resource |
| [newrelic_nrql_alert_condition.apiserver_memory_high](https://registry.terraform.io/providers/newrelic/newrelic/latest/docs/resources/nrql_alert_condition) | resource |
| [newrelic_nrql_alert_condition.node_cpu_high](https://registry.terraform.io/providers/newrelic/newrelic/latest/docs/resources/nrql_alert_condition) | resource |
| [newrelic_nrql_alert_condition.node_memory_high](https://registry.terraform.io/providers/newrelic/newrelic/latest/docs/resources/nrql_alert_condition) | resource |
| [newrelic_nrql_alert_condition.pod_cpu_high](https://registry.terraform.io/providers/newrelic/newrelic/latest/docs/resources/nrql_alert_condition) | resource |
| [newrelic_nrql_alert_condition.pod_memory_high](https://registry.terraform.io/providers/newrelic/newrelic/latest/docs/resources/nrql_alert_condition) | resource |
| [newrelic_workflow.k8s_alerts](https://registry.terraform.io/providers/newrelic/newrelic/latest/docs/resources/workflow) | resource |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_alert_email"></a> [alert\_email](#input\_alert\_email) | Email address to receive New Relic alert notifications | `string` | `"alex.dinh@lexdsolutions.com"` | no |
| <a name="input_apiserver_memory_critical_bytes"></a> [apiserver\_memory\_critical\_bytes](#input\_apiserver\_memory\_critical\_bytes) | kube-apiserver pod memory usage (bytes) critical threshold (default: 2.0 GiB) | `number` | `2147483648` | no |
| <a name="input_apiserver_memory_warning_bytes"></a> [apiserver\_memory\_warning\_bytes](#input\_apiserver\_memory\_warning\_bytes) | kube-apiserver pod memory usage (bytes) warning threshold (default: 1.5 GiB) | `number` | `1610612736` | no |
| <a name="input_node_cpu_critical_threshold"></a> [node\_cpu\_critical\_threshold](#input\_node\_cpu\_critical\_threshold) | Node CPU usage (%) critical threshold (k8s.node.cpu.usage) | `number` | `150` | no |
| <a name="input_node_cpu_warning_threshold"></a> [node\_cpu\_warning\_threshold](#input\_node\_cpu\_warning\_threshold) | Node CPU usage (%) warning threshold (k8s.node.cpu.usage) | `number` | `80` | no |
| <a name="input_node_memory_critical_bytes"></a> [node\_memory\_critical\_bytes](#input\_node\_memory\_critical\_bytes) | Node memory usage (bytes) critical threshold (default: 6.5 GiB) | `number` | `6979321856` | no |
| <a name="input_node_memory_warning_bytes"></a> [node\_memory\_warning\_bytes](#input\_node\_memory\_warning\_bytes) | Node memory usage (bytes) warning threshold (default: 5.5 GiB) | `number` | `5905580032` | no |
| <a name="input_pod_cpu_critical_threshold"></a> [pod\_cpu\_critical\_threshold](#input\_pod\_cpu\_critical\_threshold) | Pod CPU usage (%) critical threshold (k8s.pod.cpu.usage) | `number` | `35` | no |
| <a name="input_pod_cpu_warning_threshold"></a> [pod\_cpu\_warning\_threshold](#input\_pod\_cpu\_warning\_threshold) | Pod CPU usage (%) warning threshold (k8s.pod.cpu.usage) | `number` | `20` | no |
| <a name="input_pod_memory_critical_bytes"></a> [pod\_memory\_critical\_bytes](#input\_pod\_memory\_critical\_bytes) | Pod memory usage (bytes) critical threshold (default: 800 MiB) | `number` | `838860800` | no |
| <a name="input_pod_memory_warning_bytes"></a> [pod\_memory\_warning\_bytes](#input\_pod\_memory\_warning\_bytes) | Pod memory usage (bytes) warning threshold (default: 600 MiB) | `number` | `629145600` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_alert_policy_id"></a> [alert\_policy\_id](#output\_alert\_policy\_id) | The ID of the Kubernetes resource alert policy |
| <a name="output_alert_workflow_id"></a> [alert\_workflow\_id](#output\_alert\_workflow\_id) | The ID of the email notification workflow for Kubernetes alerts |
<!-- END_TF_DOCS -->

