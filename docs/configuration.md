---
type: Configuration
title: openstack-volume configuration
description: Every value of the openstack-volume blueprint with its type, limits and default. The schema is closed: an unknown key is refused.
resource: openstack-volume
tags:
  - krateo
  - openstack
  - configuration
timestamp: 2026-12-17T00:00:00+00:00
---
# Configuration

The schema (`chart/values.schema.json`) is closed at every level. `volume` is required, and inside it `name`.

| value | type | default | limits |
|---|---|---|---|
| `volume.name` | string | none, required | 1 to 255 characters, letters, digits, `.`, `_`, `-`, starting with a letter or digit |
| `volume.size` | integer | `1` | 1 to 100 GiB, whole numbers; can't be changed after creation |
| `volume.type` | string | `default` | `default`, `standard`, `ssd`, `hdd`; `default` sends no type |
| `volume.description` | string | `""` | at most 255 characters |
| `configurationRef.name` | string | `cinder-config` | the provider's `VolumeConfiguration` |
| `configurationRef.namespace` | string | `krateo-system` | where that configuration lives |
| `enabled` | boolean | `true` | only the blueprint sandbox sets it `false` |
| `global` | object | injected | set by Krateo, not by hand |

The size bounds and the list of types are in `values.schema.json`, which is also the portal form, so changing them is a
chart release. The type names must exist in the cloud: a type it does not have makes the volume fail to create. The
types listed are the common names; narrow or extend the list in the schema to match the cloud the blueprint is
registered for.

`volume.name` has no default on purpose: it is the name you will see in OpenStack. Rendering the chart needs it, so
every command in these docs sets it.

`chart/sandbox-values.yaml` is read by the blueprint sandbox only: a placeholder name and `enabled: false`, because the
Volume needs the Cinder KOG and a provider configuration the sandbox does not have. `chart/ci/default-values.yaml` is
the minimal values for the release's render gate. Neither is a default and neither is in the published package.

## The provider configuration and the project

The chart takes a reference to a `VolumeConfiguration` and nothing else about authentication. The Cinder KOG's auth
bridge signs in with the credentials of one project, and every configuration that points at it acts in that project. A
tenant's own project therefore needs its own bridge and configuration. The chart neither creates them nor takes a
credential.
