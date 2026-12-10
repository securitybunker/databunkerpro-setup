{{/*
Expand the name of the chart.
*/}}
{{- define "databunkerpro.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
If release name contains chart name it will be used as a full name.
*/}}
{{- define "databunkerpro.fullname" -}}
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
{{- define "databunkerpro.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "databunkerpro.labels" -}}
helm.sh/chart: {{ include "databunkerpro.chart" . }}
{{ include "databunkerpro.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "databunkerpro.selectorLabels" -}}
app.kubernetes.io/name: {{ include "databunkerpro.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
Create the name of the service account to use
*/}}
{{- define "databunkerpro.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "databunkerpro.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}

{{/*
Create the name of the database secret to use
*/}}
{{- define "databunkerpro.dbSecretName" -}}
{{- if .Values.database.existingSecret.name }}
{{- .Values.database.existingSecret.name }}
{{- else }}
{{- include "databunkerpro.fullname" . }}-db
{{- end }}
{{- end }}

{{/*
Base64 value for a secret key: explicit value, else the value already in the cluster, else generated.
*/}}
{{- define "databunkerpro.secretValue" -}}
{{- $secret := lookup "v1" "Secret" .ctx.Release.Namespace .name | default dict }}
{{- $current := index ($secret.data | default dict) .key }}
{{- if .value }}
{{- .value | b64enc }}
{{- else if $current }}
{{- $current }}
{{- else }}
{{- .generated | b64enc }}
{{- end }}
{{- end }}

{{/*
Name of the wrapping key secret to use
*/}}
{{- define "databunkerpro.wrappingKeySecretName" -}}
{{- (.Values.config.existingSecret).name | default (printf "%s-wrapping-key" (include "databunkerpro.fullname" .)) }}
{{- end }}

{{/*
Database name the application connects to
*/}}
{{- define "databunkerpro.databaseName" -}}
{{- if .Values.database.external }}
{{- .Values.database.externalConfig.database | default "databunkerdb" }}
{{- else }}
{{- (index .Values.database.internal .Values.database.type).auth.database | default "databunkerdb" }}
{{- end }}
{{- end }}

{{/*
External database port, defaulting by database type
*/}}
{{- define "databunkerpro.externalDbPort" -}}
{{- $cfg := .Values.database.externalConfig }}
{{- $oraclePort := ternary 1521 2484 (has $cfg.sslMode (list "" "disable" "false")) }}
{{- $cfg.port | default (get (dict "postgresql" 5432 "mysql" 3306 "oracle" $oraclePort) .Values.database.type) }}
{{- end }}

{{/*
MySQL has no "require" mode and the app ignores unknown ones, so map it to its encrypted equivalent.
*/}}
{{- define "databunkerpro.externalMysqlSslMode" -}}
{{- ternary "skip-verify" .Values.database.externalConfig.sslMode (eq .Values.database.externalConfig.sslMode "require") }}
{{- end }}

{{/*
databunker.yaml: chart defaults with the config.databunker sections on top.
Not mergeOverwrite, as it ignores false, 0 and empty values.
*/}}
{{- define "databunkerpro.config" -}}
{{- $config := .Files.Get "files/defaults.yaml" | fromYaml }}
{{- range $section, $settings := omit .Values.config.databunker "port" }}
{{- if kindIs "map" $settings }}
{{- $target := get $config $section | default dict }}
{{- range $key, $value := $settings }}
{{- $_ := set $target $key $value }}
{{- end }}
{{- $_ := set $config $section $target }}
{{- end }}
{{- end }}
{{- $_ := set $config.server "port" .Values.config.databunker.port }}
{{- toYaml $config }}
{{- end }}
