---
type: Example
title: Basic openstack-volume example
description: An OpenstackVolume composition with a 20 GiB volume on the ssd type.
resource: openstack-volume
tags:
  - krateo
  - openstack
  - example
timestamp: 2026-12-17T00:00:00+00:00
---
# Basic example

[composition.yaml](composition.yaml) is an `OpenstackVolume` named `scratch`. It needs the Cinder KOG and the
`VolumeConfiguration` `cinder-config` in `krateo-system`. Applying it creates a real OpenStack volume in the
configuration's project; deleting it deletes the volume and its data.

```sh
kubectl apply -f composition.yaml
kubectl -n my-team get volumes.tenant.blockstorage.openstack.krateo.io
```

Replace `v0-1-0` with the served version of the release you installed (the chart version with dots as dashes).
