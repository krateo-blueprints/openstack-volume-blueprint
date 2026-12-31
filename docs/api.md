---
type: API
title: openstack-volume API
description: The OpenstackVolume CRD that core-provider generates from this chart's values.schema.json, and how its served version follows the chart version.
resource: openstack-volume
tags:
  - krateo
  - openstack
  - api
timestamp: 2026-12-17T00:00:00+00:00
---
# API

core-provider reads `chart/compositiondefinition.yaml`, pulls the chart and generates a CRD from
`values.schema.json`:

| | |
|---|---|
| group | `composition.krateo.io` |
| kind | `OpenstackVolume` (the chart name, `openstack-volume`, in Pascal case) |
| version | the chart version with dots as dashes: `0.1.0` is `v0-1-0` |
| scope | namespaced |

`spec` holds the chart's values: `volume.name` is required. The composition creates one
`tenant.blockstorage.openstack.krateo.io/v3-0` `Volume` in its own namespace.

The composition's status also carries `tags.state` and `tags.notHeld` (see
[overview](overview.md#tags-on-the-volume)).
