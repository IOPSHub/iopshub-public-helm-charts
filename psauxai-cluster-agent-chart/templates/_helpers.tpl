{{/*
Expand the name of the chart.
*/}}
{{- define "base-chart.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
If release name contains chart name it will be used as a full name.
*/}}
{{- define "base-chart.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Values.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "base-chart.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "base-chart.labels" -}}
helm.sh/chart: {{ include "base-chart.chart" . }}
{{ include "base-chart.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "base-chart.selectorLabels" -}}
app.kubernetes.io/name: {{ include "base-chart.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
Create the name of the service account to use
*/}}
{{- define "base-chart.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "base-chart.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}

{{/* Load only webhook defaults from the optional deployment Secret. */}}
{{- define "psauxai-cluster-agent.webhookEntries" -}}
{{- if (default dict .Values.webhookSecret).enabled }}
{{- range $key := list "DEFAULT_GCHAT_WEBHOOK_URL" "DEFAULT_GCHAT_CRITICAL_WEBHOOK_URL" }}
- name: {{ $key }}
  valueFrom:
    secretKeyRef:
      name: {{ include "base-chart.fullname" $ }}
      key: {{ $key }}
      optional: true

{{- end }}
{{- end }}
{{- end }}

{{- define "psauxai-cluster-agent.webhookEnv" -}}
{{- with (include "psauxai-cluster-agent.webhookEntries" . | trim) }}
env:
  {{- . | nindent 2 }}
{{- end }}
{{- end }}

{{/* Supply defaults for upgrades that use --reuse-values from pre-managed-drain charts. */}}
{{- define "managedDrain.settings" -}}
{{- $defaults := dict "mode" "disabled" "leaseNamespace" .Release.Namespace "leaseName" "psaux-managed-drain" "createLease" true -}}
{{- mustMergeOverwrite $defaults (default dict .Values.managedDrain) | toYaml -}}
{{- end -}}
