---
type: Architecture
title: openstack-volume-blueprint architecture
description: What the openstack-volume chart renders, what the Cinder provider does with it, and what it leaves out.
resource: openstack-volume
tags:
  - krateo
  - openstack
  - architecture
timestamp: 2026-12-17T00:00:00+00:00
---
# Overview

## What it renders

| kind | name | purpose |
|---|---|---|
| `tenant.blockstorage.openstack.krateo.io/v3-0` `Volume` | the release name | one empty Cinder volume |

`spec.configurationRef` names one `VolumeConfiguration` in one namespace. `spec.volume` carries `name`, `size`, and,
when set, `volume_type` and `description`. The volume type `default` sends no type, so the cloud applies its default;
any other value is sent by name.

## Tags on the volume

A composition's tags are Kubernetes labels. Where the platform lists the tag keys it mirrors (the ConfigMap `krateo-system/cmp-tag-properties`, key `keys`, split at commas, blanks and line breaks), the chart renders one `VolumeMetadataItem` per mirrored key the composition carries with a value: `volume_id` the volume's id, `key`, `value`. They are read with `lookup`, so a plain `helm template` renders none, and none are rendered while the ConfigMap is missing, the composition carries no mirrored key, or the volume has no id yet (the next reconcile, once the `Volume` has one, renders them).

Only keys in that list are written; ordinary labels such as `app.kubernetes.io/name` never are. A listed key outside the list's own rule (letters, digits, `-` and `_`) is left out and the others are still written: the list belongs to the platform, so a mistake in it never stops an order. A mirrored key the composition carries but that cannot be written is left out, never stops the render, and is listed in `notHeld` (below): the value is empty, the value is longer than 255 characters, the key has other characters than those above, or more than 50 tags would be on one volume (the first 50 in the list's order are written). A label without a prefix (a key with no `/`) whose key is not on the list is listed too (`not on the platform's key list`; prefixed labels such as `app.kubernetes.io/name` are not tags). Where the list itself is missing, `notHeld` has the single entry `(all)`, saying that the platform's key list was not found.

A key set by hand on the volume with the same name is taken over by the platform and removed with the volume.

The chart writes a tag only where the platform serves the `VolumeMetadataItem` kind (it checks the API version of the chart's own `kog.resourceGroup`). That kind comes with the Cinder KOG provider 0.2.0 or later; with an older provider the chart keeps working and only the tags in OpenStack are missing. The kind has its own `VolumeMetadataItemConfiguration`, of the same name as the other configurations (`configurationRef.name`), which the platform creates with the provider.

Whether the tags were taken up is always visible: the chart renders a small ConfigMap `<release name>-tags` (the Helm release's name, which is the composition's name with a short ending from its UID; find it by the label `krateo.io/composition-id`, whose value is the composition's UID) whose `state` is `requested` (there are tags to write and the platform serves the `VolumeMetadataItem` kind, so the tag objects are requested from the provider; the objects themselves show whether they arrived), `not-served` (there are tags to write but the kind is not served, for instance a provider older than the one that has it, or one whose `VolumeMetadataItem` kind sits in another API group than `kog.resourceGroup`) or `none` (there is no tag to write). `message` is one sentence for the person and is empty unless the state is `not-served`. `notHeld` has one `<key>: <reason>` line per label that is not written, and is empty when there is none.

### On the composition's status

`chart/compositiondefinition.yaml` adds `status.tags.state` and `status.tags.notHeld` (a list of `key` and `reason`) to the composition's status, read from the ConfigMap by the RESTAction in `chart/tags-restaction.yaml`: apply that file first, once. It needs snowplow and authn. A platform that registers the blueprint with its own CompositionDefinition needs the same `apiRef` and `statusDataTemplate` there; without them the ConfigMap is the only record.

## What the provider does with it

- **Create only.** The provider has no update verb: Cinder's update accepts a name, a description and metadata only, so
  a changed size or type is drift no update could fix. A change to the composition after creation shows as a
  not-up-to-date condition naming the field, and sends nothing.
- **Ready means the volume exists.** The first successful read makes the object Ready, whatever the volume's state.
  `status.volume.status` is `available` when the volume can be used.
- **Delete removes the volume and its data.**

## What it leaves out

No image or bootable source, no snapshot, no attachment to a server, no encryption or QoS choice. The chart takes no
credential: the project is the provider configuration's.
