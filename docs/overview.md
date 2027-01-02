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

Whether the tags were taken up is always visible: the chart renders a small ConfigMap `<release name>-tags` (the Helm release's name, which is the composition's name with a short ending from its UID; find it by the label `krateo.io/composition-id`, whose value is the composition's UID) whose `state` is `requested` (there are tags to write and the platform serves the `VolumeMetadataItem` kind, so the tag objects are requested from the provider; the objects themselves show whether they arrived), `partial` (as `requested`, and OpenStack did not accept at least one of them), `not-served` (there are tags to write but the kind is not served, for instance a provider older than the one that has it, or one whose `VolumeMetadataItem` kind sits in another API group than `kog.resourceGroup`) or `none` (there is no tag to write). `message` is one sentence for the person and is empty unless the state is `not-served`. `notHeld` has one `<key>: <reason>` line per tag that OpenStack did not accept, then one per label that is not written, and is empty when there is none.

**Tags that OpenStack did not accept.** The chart reads each `VolumeMetadataItem` it renders, by name, and names the ones whose `Ready` condition says so: `<key>: not allowed (<type>/<object name>)`, `not found` or `other`, with `volume` as the type. Only the status and reason of the conditions are read; no condition message and no text from OpenStack is copied. A tag that is pending, has no condition yet or does not exist yet gives no line. A refusal shows at the controller's next pass and the line goes once the provider has written the tag; allow about one to two minutes after each. These lines come first, so that a platform that shows only the first lines of `notHeld` keeps them.

The ConfigMap is the record; a platform may project it onto the composition's status, and finds it by the label `krateo.io/composition-report: "tags"`. The blueprint itself writes nothing to the status.

## What the provider does with it

- **Name and description can be changed; size and type can't.** Cinder's update accepts a name, a description and
  metadata only; a size or type change is an action of its own (extend, retype) that the provider does not call. A
  changed size or type stops the render and names the field. A provider with no volume update sends no change at all.
- **Ready means the volume exists.** The first successful read makes the object Ready, whatever the volume's state.
  `status.volume.status` is `available` when the volume can be used.
- **Delete removes the volume and its data.**

## What it leaves out

No image or bootable source, no snapshot, no attachment to a server, no encryption or QoS choice. The chart takes no
credential: the project is the provider configuration's.
