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
| [newrelic_one_dashboard_json.dashboard](https://registry.terraform.io/providers/newrelic/newrelic/latest/docs/resources/one_dashboard_json) | resource |

## Inputs

No inputs.

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_dashboard_guid"></a> [dashboard\_guid](#output\_dashboard\_guid) | The unique entity identifier of the dashboard in New Relic |
| <a name="output_dashboard_url"></a> [dashboard\_url](#output\_dashboard\_url) | The URL for viewing the dashboard |
<!-- END_TF_DOCS -->

