# openstack-volume-blueprint

## What is this

A [Krateo](https://krateo.io) blueprint that lets a tenant create an OpenStack block-storage volume from the portal
form, in the tenant's own OpenStack project, through the [Cinder KOG](https://github.com/krateo-blueprints/openstack-cinder-provider-kog).

- one empty `Volume`, of the size (GiB) and type you choose

The object is namespaced and lives in the composition's namespace. No Secret, no image, no credential. Attaching the
volume to a server is out of scope.

## Read this before you install

- **It creates a real OpenStack volume**, in the project of the provider configuration you reference.
- **Deleting the composition deletes the volume and its data.**
- **Size and type are fixed at creation; name and description can be changed.** A changed size or type stops the
  render and names the field. A changed name or description needs openstack-cinder-provider-kog 0.3.0; with an earlier one it
  sends nothing, and the object says `UpdateNotDeclared`.
- **It needs the Cinder KOG, release 0.1.0 or later** (0.2.0 for the tags, 0.3.0 for a changed name or description), and a `VolumeConfiguration`. By default the chart names
  `cinder-config` in `krateo-system` (`configurationRef`).
- **Tags.** The platform's mirrored tags on the composition are written as volume metadata. A label that is not written
  is listed with its reason in the `<release name>-tags` ConfigMap, which also names tags that OpenStack did not accept. The ConfigMap is the record;
  a platform may project it onto the composition's status, and finds it by the label `krateo.io/composition-report: "tags"`.
  See [overview](docs/overview.md#tags-on-the-volume).
  Each `VolumeMetadataItem` names the tag it stands for, for status reports, in two annotations: `krateo.io/report-item`
  (the key, never the value) and `krateo.io/report-resource` (`volume/<object name>`).
- **The project is the configuration's.** The chart takes a reference, never a credential.

## Install

Published to `oci://ghcr.io/krateo-blueprints/charts/openstack-volume`, on the marketplace channel `blueprints`.

```sh
helm install scratch oci://ghcr.io/krateo-blueprints/charts/openstack-volume --version <version> \
  --namespace my-team --set volume.name=scratch --set volume.size=20
```

As a composition, core-provider generates the `OpenstackVolume` kind from the chart's schema; see [docs/usage.md](docs/usage.md).

## Configure

| value | default | what it is |
|---|---|---|
| `volume.name` | none, required | the volume's name in OpenStack |
| `volume.size` | `1` | size in GiB, 1 to 100 |
| `volume.type` | `default` | `default`, `standard`, `ssd` or `hdd`; `default` lets the cloud choose |
| `volume.description` | `""` | free text, at most 255 characters |
| `configurationRef` | `cinder-config` in `krateo-system` | the provider's `VolumeConfiguration` |

The schema is closed: an unknown value is refused. See [docs/configuration.md](docs/configuration.md).

## Examples

[examples/basic](examples/basic) is an `OpenstackVolume` of 20 GiB on the `ssd` type.

## Docs

- [docs/overview.md](docs/overview.md): what the chart renders and what the provider does with it
- [docs/configuration.md](docs/configuration.md): every value, its limits and default
- [docs/usage.md](docs/usage.md): installing, what a tenant sees, limits, manual acceptance
- [docs/api.md](docs/api.md): the generated kind and served version
- [docs/examples.md](docs/examples.md): the examples
- [docs/release.md](docs/release.md): how to release, and the tag rule
- [docs/log.md](docs/log.md): what changed and why

## Develop & release

```sh
helm plugin install https://github.com/helm-unittest/helm-unittest --version 1.2.1
helm unittest "$(hack/stamp.sh)"      # the chart's tests, on a copy with the version stamped
helm lint --strict "$(hack/stamp.sh)" --set volume.name=example-volume
```

`lint.yaml` must pass on a commit before `release-oci.yaml` will publish it. Then tag `X.Y.Z` on `main`: the tag is
the published chart version, stamped into `Chart.yaml` and the CompositionDefinition. See [docs/release.md](docs/release.md).

Licensed under the Apache License 2.0.

## Which project

The platform assigns the project of a namespace; the application does not choose it. Set the project binding before the first network or volume is created. One that already exists under another configuration keeps running, but can't be changed any more: the render stops with "this volume already exists in the project it was created in; it can't be moved to another project". Create it again in the assigned project and delete the old one.
