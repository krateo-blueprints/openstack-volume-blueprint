{{- /* The cut at 63 never removes anything: Helm allows release names of at most 53 characters ("<composition name>-" plus 8), so the composition name (at most 44 characters, unique in its namespace) is always kept whole. */ -}}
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

{{- /* The id the cloud assigned to this composition's Volume, read from its status, or "" while the object does not
       exist or has no id yet. A render with no cluster (helm template, CI) returns "". */ -}}
{{- define "openstack-volume.volumeId" -}}
{{- $obj := lookup (printf "%s/v3-0" .Values.kog.resourceGroup) "Volume" .Release.Namespace (include "openstack-volume.name" .) -}}
{{- if $obj -}}{{- dig "status" "volume" "id" "" $obj -}}{{- end -}}
{{- end -}}

{{- /* An object that already exists stays in the project it was created in: when the configuration this render assigns is not the one
       the live Volume carries (read by its own name, in the release namespace), the render stops. A render with no cluster finds no
       object and goes on. */ -}}
{{- define "openstack-volume.sameProject" -}}
{{- $want := (include "openstack-volume.configurationRef" .) | fromYaml -}}
{{- $live := lookup (printf "%s/v3-0" .Values.kog.resourceGroup) "Volume" .Release.Namespace (include "openstack-volume.name" .) -}}
{{- if and $live (hasKey $live "spec") (hasKey $live.spec "configurationRef") -}}
{{- $have := $live.spec.configurationRef -}}
{{- if or (ne ($have.name | default "") $want.configurationRef.name) (ne ($have.namespace | default "krateo-system") $want.configurationRef.namespace) -}}
{{- fail "this volume already exists in the project it was created in; it can't be moved to another project" -}}
{{- end -}}
{{- end -}}
{{- end -}}

{{- /* Which provider configuration authenticates the objects, and so which OpenStack project they land in. The person does not choose it:
       the platform decides it from the namespace the application is in, by one named object in krateo-system,
       project-binding-<namespace> (a ConfigMap the platform writes). The namespace is .Release.Namespace, never a value.
       The configurationRef values stay for applications that already carry them: today's default is accepted; any other value that
       is not what the binding assigns stops the render. With no binding the default is used only while the platform's own switch
       (cmp-project-binding-settings, fallbackToDefault) is not "false"; otherwise the render stops. A render with no cluster
       (helm template, CI) finds no object and behaves as the fallback. The binding is read by name (one object), never listed. */ -}}
{{- define "openstack-volume.configurationRef" -}}
{{- $v := .Values.configurationRef -}}
{{- $isDefault := and (eq $v.name "cinder-config") (eq $v.namespace "krateo-system") -}}
{{- $b := lookup "v1" "ConfigMap" "krateo-system" (printf "project-binding-%s" .Release.Namespace) -}}
{{- $s := lookup "v1" "ConfigMap" "krateo-system" "cmp-project-binding-settings" -}}
{{- $fallback := true -}}
{{- if and $s $s.data (eq (get $s.data "fallbackToDefault" | default "" | toString) "false") -}}{{- $fallback = false -}}{{- end -}}
{{- $name := "" -}}{{- $ns := "" -}}
{{- if $b -}}
{{- $name = get ($b.data | default dict) "cinderConfiguration" | default "" | toString -}}
{{- $ns = get ($b.data | default dict) "configurationNamespace" | default "krateo-system" | toString -}}
{{- if not $name -}}{{- fail "the project set up for this namespace names no provider configuration for this kind of object" -}}{{- end -}}
{{- if and (not $isDefault) (or (ne $v.name $name) (ne $v.namespace $ns)) -}}{{- fail "configurationRef names a provider configuration other than the one the platform assigned to this namespace; remove it or leave the default" -}}{{- end -}}
{{- else if $fallback -}}
{{- if not $isDefault -}}{{- fail "configurationRef names a provider configuration, and this namespace has no project set up; leave the default" -}}{{- end -}}
{{- $name = $v.name -}}{{- $ns = $v.namespace -}}
{{- else -}}
{{- fail "no project is set up for this namespace" -}}
{{- end -}}
configurationRef:
  name: {{ $name | quote }}
  namespace: {{ $ns | quote }}
{{- end -}}
