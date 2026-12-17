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
