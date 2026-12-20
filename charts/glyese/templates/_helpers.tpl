{{- define "glyese.name" -}}
{{- .Release.Name -}}
{{- end -}}

{{- define "glyese.labels" -}}
app.kubernetes.io/name: glyese
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/version: {{ .Values.image.tag | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
helm.sh/chart: {{ .Chart.Name }}-{{ .Chart.Version }}
{{- end -}}

{{- define "glyese.selector" -}}
app.kubernetes.io/name: glyese
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/component: web
{{- end -}}

{{/* Numele clusterului CloudNativePG; secretul lui cu adresa bazei e "<nume>-app". */}}
{{- define "glyese.db" -}}
{{- printf "%s-db" .Release.Name -}}
{{- end -}}
