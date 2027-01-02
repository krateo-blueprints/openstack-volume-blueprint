---
type: Log
title: openstack-volume changelog
description: Notable changes to the openstack-volume blueprint, with the decisions behind each.
resource: openstack-volume
tags:
  - krateo
  - openstack
  - changelog
timestamp: 2026-12-17T00:00:00+00:00
---
# Log

## Unreleased: the objects can carry a request id

- Where the platform sets `sendRequestId: "true"` in the ConfigMap `cmp-project-binding-settings` (`krateo-system`), each object is
  created with `spec.X-Openstack-Request-Id: req-<the composition's UID>`. OpenStack records it for the calls that create,
  change and delete the object, so they can be found by the composition's UID. Off by default.
- Switch it on only after the provider has the field (openstack-cinder-provider-kog 0.3.0): an older one refuses or drops it.
- An object that already exists keeps what it has. The provider can't apply a later change of this field.
- It names the composition, not one change of it, and is no proof of who asked.

## Unreleased: a changed order reaches OpenStack or is refused

- A changed `volume.name` or `volume.description` reaches Cinder, and an emptied description clears it. This needs
  openstack-cinder-provider-kog 0.3.0; with an earlier one the object reports that it is not up to date.
- A changed `volume.size` or `volume.type` stops the render once the volume exists, naming the field. The size is
  compared with what the volume has, so an order whose size was changed with an earlier version is refused until it
  names the real size.
- The sentence is fixed text. The application shows it where the platform lists this chart in core-provider's
  `errorTexts.checkedCharts`; otherwise it shows the file and the line.
- Spaces around the description are no longer sent: Cinder removes them.
- An order whose description was emptied with an earlier version no longer shows that it had one: set one and empty
  it again.

## Unreleased: the status names tags that OpenStack did not accept

Each `VolumeMetadataItem` the chart renders is read back by name. One that is not accepted gives a line `<key>: not allowed`, `not found` or `other (<type>/<object name>)` in `notHeld` of the `<release name>-tags` ConfigMap, and `state` is then `partial`. Condition messages are never copied. CI renders the chart against a throwaway API server (`hack/check-tag-refusals.py`).

## Unreleased: each tag object names its tag

Every `VolumeMetadataItem` carries `krateo.io/report-item` (the tag key, never the value) and `krateo.io/report-resource` (`volume/<object name>`), for status reports. Object names and specs are unchanged.

## Unreleased: tags that are not written are reported

`data.notHeld` of the `<release name>-tags` ConfigMap lists each label that is not written, with its reason (not on the platform's key list, no list, empty value, over 255 characters, over 50); a value that is too long no longer stops the render. The ConfigMap is the record; a platform may project it onto the composition's status, and finds it by the label `krateo.io/composition-report: "tags"`.

## Unreleased: tags on the volume

`templates/tag-properties.yaml` renders one `VolumeMetadataItem` per mirrored tag the composition carries (see overview). Written only where the platform serves the `VolumeMetadataItem` kind (Cinder KOG provider 0.2.0 or later).

## Unreleased: runs-on and the vocabulary check

`krateo.io/runs-on: openstack` (PUBLISHING.md rule 24: the result runs on an OpenStack cloud). New `hack/check_marketplace.py` holds kind, category,
maturity and runs-on to the Marketplace vocabulary, which lint fetches from the charts repository at a pinned commit; an outcome without a runs-on fails
it. The Chart.yaml comment about `krateo.io/creates` no longer says release-oci stamps it (it does not): the key is the author's, and absent means unknown.

## Unreleased: initial

A blueprint that creates a tenant block-storage volume through the Cinder KOG.

### Decisions

**The kind comes from a released KOG.** `Volume` is in openstack-cinder-provider-kog 0.1.0, its only release. Nothing is
pinned to a pre-release.

**Size and type bounds are in the schema.** The schema is the portal form, so the minimum (1), the maximum (100) and the
type list live there, with the chart-defaults check keeping the defaults equal to `values.yaml`.

**`default` sends no type.** Cinder applies its default type when none is sent, and a named default type differs per
cloud.

**No credential, no Secret.** The chart takes a reference to the `VolumeConfiguration` and never a credential.

**No attachment, image or snapshot.** Out of scope; the Volume kind supports an image reference, which the chart does not
expose.

**No status projection.** The `Volume` exposes its id and state in its own status, which a tenant reads on the object.
The sibling blueprints project nothing into the composition's status, and projecting the KOG object needs an extra
RESTAction and a grant, so it is left out until it is asked for.

**`krateo.io/creates` is not written.** The release stamps it from a render (publishing rule 20).

**No install test in CI.** The `Volume` CRD is generated at runtime from the KOG's OpenAPI document and nothing here can
run a Cinder, so CI runs the unit tests and the acceptance in usage.md is manual.
