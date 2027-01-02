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

{{- /* The composition's tags, sorted once so that the VolumeMetadataItem objects, and the status ConfigMap agree.
       Prints a JSON object {"tags": [{"key","value"}], "notHeld": [{"key","reason"}]}:
       - the keys are those the platform lists (ConfigMap krateo-system/cmp-tag-properties, key `keys`, split at commas, blanks
         and line breaks) that the composition carries as a label;
       - tags: what can be written, in the list's order, at most 50;
       - notHeld: the labels that are not written, each with its reason: listed keys that cannot be written, then every label
         without a prefix (no "/") whose key is not listed, so that nothing is dropped silently. Without the list there is one
         entry "(all)" instead of one per label. None of them stops the render. The reasons hold no colon: the ConfigMap keeps
         one "<key>: <reason>" line per entry.
       The namespace is cross-checked against the release's; a render with no cluster finds nothing. */ -}}
{{- define "openstack-volume.tags" -}}
{{- $g := .Values.global }}
{{- $keys := list }}
{{- $haveList := false }}
{{- $labels := dict }}
{{- /* The ConfigMap is read from the platform namespace only, never from a value: a tenant can edit its own composition. */}}
{{- $cm := lookup "v1" "ConfigMap" "krateo-system" "cmp-tag-properties" }}
{{- if and $cm (hasKey $cm "data") (hasKey $cm.data "keys") }}
{{- $haveList = true }}
{{- $keys = regexSplit "[,\\s]+" (trim $cm.data.keys) -1 | compact | uniq }}
{{- end }}
{{- if and $g.compositionApiVersion $g.compositionKind $g.compositionName (eq ($g.compositionNamespace | default "") $.Release.Namespace) }}
{{- $self := lookup $g.compositionApiVersion $g.compositionKind $.Release.Namespace $g.compositionName }}
{{- if and $self (hasKey $self "metadata") (hasKey $self.metadata "labels") }}{{ $labels = $self.metadata.labels }}{{ end }}
{{- end }}
{{- $tags := list }}
{{- $notHeld := list }}
{{- range $key := $keys }}
{{- if hasKey $labels $key }}
{{- $value := get $labels $key | default "" }}
{{- $reason := "" }}
{{- if not (regexMatch "^[A-Za-z0-9_-]+$" $key) }}
{{- $reason = "the key has characters other than letters, digits, - and _" }}
{{- else if not $value }}
{{- $reason = "the value is empty" }}
{{- else if gt (len $value) 255 }}
{{- $reason = "the value is longer than 255 characters" }}
{{- else if ge (len $tags) 50 }}
{{- $reason = "over the limit of 50 tags on one resource" }}
{{- end }}
{{- if $reason }}
{{- $notHeld = append $notHeld (dict "key" $key "reason" $reason) }}
{{- else }}
{{- $tags = append $tags (dict "key" $key "value" $value) }}
{{- end }}
{{- end }}
{{- end }}
{{- $unlisted := list }}
{{- range $key := keys $labels | sortAlpha }}
{{- if and (not (contains "/" $key)) (not (has $key $keys)) }}{{ $unlisted = append $unlisted $key }}{{ end }}
{{- end }}
{{- if and $unlisted (not $haveList) }}
{{- $notHeld = append $notHeld (dict "key" "(all)" "reason" "the platform's key list was not found") }}
{{- else }}
{{- range $key := $unlisted }}
{{- $notHeld = append $notHeld (dict "key" $key "reason" "not on the platform's key list") }}
{{- end }}
{{- end }}
{{- dict "tags" $tags "notHeld" $notHeld | toJson -}}
{{- end -}}

{{- /* The sentence for tags that are set on a platform that does not serve the VolumeMetadataItem kind. */ -}}
{{- define "openstack-volume.notServedMessage" -}}
Tags are set, but this platform can't write them to the volume yet. They stay on this object until the volume provider is updated.
{{- end -}}

{{- /* The name of the status ConfigMap. */ -}}
{{- define "openstack-volume.tagsName" -}}
{{- printf "%s-tags" (include "openstack-volume.name" . | trunc 57 | trimSuffix "-") -}}
{{- end -}}

{{- /* The name of the VolumeMetadataItem of one tag. Arguments: root, volumeId, key. */ -}}
{{- define "openstack-volume.tagObjectName" -}}
{{- printf "%s-meta-%s" (include "openstack-volume.name" .root | trunc 40 | trimSuffix "-") (sha256sum (printf "%s/%s" .volumeId .key) | trunc 10) -}}
{{- end -}}

{{- /* What a live tag object says about its tag: "not allowed", "not found", "other", or "" (held, pending, being deleted or not there
       yet). Read from the status and reason of its conditions only: no condition message, and no text from OpenStack, is ever copied. */ -}}
{{- define "openstack-volume.tagRefusal" -}}
{{- $ready := dict -}}{{- $synced := dict -}}
{{- range dig "status" "conditions" (list) . -}}
{{- if eq .type "Ready" -}}{{- $ready = . -}}{{- end -}}
{{- if eq .type "Synced" -}}{{- $synced = . -}}{{- end -}}
{{- end -}}
{{- $reason := $ready.reason | default "" -}}
{{- if and (eq ($ready.status | default "") "False") (ne $reason "Pending") (not (dig "metadata" "deletionTimestamp" "" .)) -}}
{{- if eq $reason "AuthorizationDenied" -}}not allowed
{{- else if contains "NotFound" $reason -}}not found
{{- else if or (eq ($synced.status | default "") "False") (regexMatch "Failed|Refused|Unreachable" $reason) -}}other
{{- end -}}
{{- end -}}
{{- end -}}

{{- /* The global request id for the calls that create, change and delete one object of this composition: req-<the composition's UID>.
       OpenStack writes it into its own records, so they can be found by the composition's UID. It names the composition, not one
       change of it, and proves nothing about who asked. Arguments: root context, apiVersion, kind, object name.
       It is decided when the object is created, and only where the platform says its provider knows the field
       (cmp-project-binding-settings, key sendRequestId: "true"). An object that already exists keeps what it has, with or without:
       the provider can't apply a later change of this field and would report the object as not up to date. */ -}}
{{- define "openstack-volume.requestId" -}}
{{- $live := lookup .apiVersion .kind .root.Release.Namespace .objectName -}}
{{- if $live -}}
{{- dig "spec" "X-Openstack-Request-Id" "" $live -}}
{{- else -}}
{{- $s := lookup "v1" "ConfigMap" "krateo-system" "cmp-project-binding-settings" -}}
{{- $uid := .root.Values.global.compositionId | default "" | toString -}}
{{- if and $s $s.data (eq (get $s.data "sendRequestId" | default "" | toString) "true") (regexMatch "^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$" $uid) -}}
req-{{ $uid }}
{{- end -}}
{{- end -}}
{{- end -}}
