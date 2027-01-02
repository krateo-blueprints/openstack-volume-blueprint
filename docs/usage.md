---
type: Usage
title: Using the openstack-volume blueprint
description: Installing the openstack-volume blueprint as a composition or with helm, what it needs first, what a tenant sees, deleting, and the manual acceptance.
resource: openstack-volume
tags:
  - krateo
  - openstack
  - usage
timestamp: 2026-12-17T00:00:00+00:00
---
# Usage

## Needs first

- [openstack-cinder-provider-kog](https://github.com/krateo-blueprints/openstack-cinder-provider-kog) 0.1.0 or later (0.2.0 or later for the tags, 0.3.0 for a changed name or description)
  installed as the **tenant instance** (its `restdefinitions.volume.resourceGroup` set to `tenant.blockstorage.openstack.krateo.io`, the value `kog.resourceGroup`, and its auth bridge on a clouds file for a service user that holds only `member` on the tenant project; child-sso-federation installs it with `openstack.tenantServiceUser.enabled`), so that `volumes.tenant.blockstorage.openstack.krateo.io` exists. Released tags only; a pre-release is not
  supported.
- A `VolumeConfiguration` the chart can name (`cinder-config` in `krateo-system` by default), with the bearer-token
  Secret the KOG documents. The Secret holds a placeholder: the KOG's auth bridge injects the real token. The bridge
  decides the OpenStack project.

## As a composition

```yaml
apiVersion: composition.krateo.io/v0-1-4   # v<chart version, dots as dashes>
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

## With helm

```sh
helm install scratch oci://ghcr.io/krateo-blueprints/charts/openstack-volume --version 0.1.4 \
  --namespace my-team --set volume.name=scratch --set volume.size=20
kubectl -n my-team get volumes.tenant.blockstorage.openstack.krateo.io
```

## What a tenant sees

In the portal: a form with the volume name, the size in GiB, the volume type and a description. After creating it, the
composition lists one `Volume`. Its status carries the OpenStack id (`status.volume.id`) and the volume's state
(`status.volume.status`, `available` when usable), size and type. This blueprint does not project those into the
composition's own status. In OpenStack the volume appears under Volumes, in the project of the configuration.

## Limits

- Size 1 to 100 GiB, whole numbers; type one of the listed names.
- Empty volumes only: no image, snapshot or attachment.
- Size and type cannot be changed in place: the render stops and names the field. Delete and recreate the composition
  (and the data with it). The name and the description can be changed.
- Cinder volume names are not unique; the chart does not stop two volumes of the same name.
- Quotas are the project's: a volume over quota fails to create and the object reports it.

## Deleting

Deleting the composition deletes the volume and its data. A volume that is attached or in use is refused by Cinder
until it is detached, and the deletion retries.

## Testing

A render and unit test needs no cluster: `helm unittest "$(hack/stamp.sh)"`. The `Volume` CRD is generated at runtime
by oasgen-provider from the KOG's OpenAPI document, so it is not in a chart that CI could apply, and a faithful install
test needs a Cinder. Acceptance is therefore manual, on a platform with the KOG and a project:

1. Create the composition above. Expect a `Volume` Ready and, in OpenStack, a volume of that name, size and type in the
   right project, reaching `available`.
2. Create one with `type: default`. Expect the cloud's default type.
3. Ask for a type the cloud lacks. Expect the object to report the failure.
4. Delete the composition. Expect the volume gone in OpenStack.
