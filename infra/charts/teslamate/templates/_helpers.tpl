{{/*
Expand the name of the chart.
*/}}
{{- define "teslamate.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/*
Create a default fully qualified app name.
*/}}
{{- define "teslamate.fullname" -}}
{{- if .Values.fullnameOverride -}}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- $name := default .Chart.Name .Values.nameOverride -}}
{{- if contains $name .Release.Name -}}
{{- .Release.Name | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}
{{- end -}}

{{/*
Common labels
*/}}
{{- define "teslamate.labels" -}}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/part-of: {{ include "teslamate.name" . }}
{{- end -}}

{{/*
Component selector labels
*/}}
{{- define "teslamate.selectorLabels" -}}
app.kubernetes.io/name: {{ include "teslamate.name" .context }}
app.kubernetes.io/instance: {{ .context.Release.Name }}
app.kubernetes.io/component: {{ .component }}
{{- end -}}

{{/*
Component resource names
*/}}
{{- define "teslamate.bridgeName" -}}
{{- printf "%s-bridge" (include "teslamate.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "teslamate.postgresName" -}}
{{- printf "%s-postgres" (include "teslamate.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "teslamate.grafanaName" -}}
{{- printf "%s-grafana" (include "teslamate.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}
