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

{{- /* The oldest openstack-cinder-provider-kog that serves the VolumeMetadataItem kind, as the chart of that KOG
       numbers it. OPEN: empty until the kind has been proved against a real OpenStack. While it is empty the chart
       writes no tag at all, so a platform whose KOG does not serve the kind is never sent an object it cannot store.
       It is a constant of this chart, not a value: a tenant cannot set it. The only other way to switch the tags
       on is global.tagKogMin, which Krateo replaces on every render, so it exists for the chart's own tests. */ -}}
{{- define "openstack-volume.tagKogMin" -}}
{{- /* set this to the first KOG version that serves VolumeMetadataItem */ -}}
{{- end -}}

{{- /* The id the cloud assigned to this composition's Volume, read from its status, or "" while the object does not
       exist or has no id yet. A render with no cluster (helm template, CI) returns "". */ -}}
{{- define "openstack-volume.volumeId" -}}
{{- $obj := lookup (printf "%s/v3-0" .Values.kog.resourceGroup) "Volume" .Release.Namespace (include "openstack-volume.name" .) -}}
{{- if $obj -}}{{- dig "status" "volume" "id" "" $obj -}}{{- end -}}
{{- end -}}
