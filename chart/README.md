# Storage volume on OpenStack

Creates one empty storage volume, of the size and type you choose, in your own OpenStack project. Your application's tags are written on it too.
If a tag isn't written, the `<release name>-tags` ConfigMap next to your application says which and why.
Attaching it to a server isn't part of this blueprint.

## What must exist first
- The [OpenStack storage provider](https://github.com/krateo-blueprints/openstack-cinder-provider-kog), 0.1.0 or later, set up for the project.
  Tags need 0.2.0 or later: with an older one the volume is created without them.
- Its configuration, `cinder-config` in `krateo-system` unless your platform assigns another one.

How to set both up: <https://github.com/krateo-blueprints/openstack-volume-blueprint/blob/main/docs/usage.md>

## What you choose
- **Name** of the volume in OpenStack
- **Size**, 1 to 100 GiB
- **Type**: `default` lets the cloud choose; `standard`, `ssd` and `hdd` work only if your cloud has a type of that name
- **Description**, if you like

The name and the description can be changed later; size and type can't.

## Delete it
**Deleting it deletes the volume and all data on it.** OpenStack refuses that while the volume is attached to a server; detach it first.
