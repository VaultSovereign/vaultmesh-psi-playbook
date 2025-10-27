{{/*
Expand the name of the chart.
*/}}
{{- define "vaultmesh-psi-swarm.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
*/}}
{{- define "vaultmesh-psi-swarm.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride }}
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
{{- define "vaultmesh-psi-swarm.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "vaultmesh-psi-swarm.labels" -}}
helm.sh/chart: {{ include "vaultmesh-psi-swarm.chart" . }}
{{ include "vaultmesh-psi-swarm.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "vaultmesh-psi-swarm.selectorLabels" -}}
app.kubernetes.io/name: {{ include "vaultmesh-psi-swarm.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
Create the name of the service account to use
*/}}
{{- define "vaultmesh-psi-swarm.serviceAccountName" -}}
{{- if .Values.psiSwarm.serviceAccount.create }}
{{- default (include "vaultmesh-psi-swarm.fullname" .) .Values.psiSwarm.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.psiSwarm.serviceAccount.name }}
{{- end }}
{{- end }}
