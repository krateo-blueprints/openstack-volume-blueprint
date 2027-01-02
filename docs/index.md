---
type: Component
title: openstack-volume-blueprint
description: A Krateo blueprint that creates an empty block-storage volume in the tenant's own OpenStack project, through the Cinder KOG.
resource: openstack-volume
tags:
  - krateo
  - openstack
  - storage
timestamp: 2026-12-17T00:00:00+00:00
---
# openstack-volume-blueprint

A Krateo blueprint for a tenant to create an OpenStack block-storage volume from the portal form.

| | |
|---|---|
| published | `oci://ghcr.io/krateo-blueprints/charts/openstack-volume` |
| channel | blueprints |
| chart version | the release tag (`CHART_VERSION` in the source, stamped at release) |
| generated kind | `OpenstackVolume`, served at `composition.krateo.io/v<version, dots as dashes>` |
| needs | [openstack-cinder-provider-kog](https://github.com/krateo-blueprints/openstack-cinder-provider-kog) 0.1.0 or later (0.2.0 or later for the tags, 0.3.0 for a changed name or description) |

It creates one empty `Volume` (`tenant.blockstorage.openstack.krateo.io/v3-0`) of the size and type you choose, in the
OpenStack project the referenced provider configuration belongs to. It stores no credential. Attaching the volume to a
server is out of scope.

## Where to go next

- [overview.md](overview.md): what the chart renders and what it leaves to the provider
- [configuration.md](configuration.md): every value, its limits and its default
- [usage.md](usage.md): what it needs first, installing, what a tenant sees, limits, manual acceptance
- [api.md](api.md): the generated `OpenstackVolume` CRD
- [examples.md](examples.md): a composition to copy
- [release.md](release.md): how a version is released
- [log.md](log.md): what changed and why
