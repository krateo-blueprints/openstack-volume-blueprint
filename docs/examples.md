---
type: ExampleIndex
title: openstack-volume examples
description: Index of runnable examples for the openstack-volume blueprint.
resource: openstack-volume
tags:
  - krateo
  - openstack
  - examples
timestamp: 2026-12-17T00:00:00+00:00
---
# Examples

- [examples/basic](../examples/basic): an `OpenstackVolume` of 20 GiB on the `ssd` type.

```yaml
apiVersion: composition.krateo.io/v0-1-0   # v<chart version, dots as dashes>
kind: OpenstackVolume
metadata:
  name: scratch
  namespace: my-team
spec:
  volume:
    name: scratch
    size: 20
    type: ssd
```
