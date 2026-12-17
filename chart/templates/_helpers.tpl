{{- define "openstack-volume.name" -}}
{{- .Release.Name | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "openstack-volume.labels" -}}
app.kubernetes.io/name: openstack-volume
app.kubernetes.io/instance: {{ .Release.Name | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
# The composition's UID (global.compositionId, injected by Krateo). Read with a default and never `required`: the render
# that records the chart's images does not inject global.*.
krateo.io/composition-id: {{ .Values.global.compositionId | default "" | quote }}
{{- end -}}
