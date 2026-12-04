---
title: Dokploy Installation & Configuration
meta_desc: Information on how to install and configure the Dokploy provider for Pulumi.
layout: package
---

## Installation

The Dokploy provider is available as a package in these Pulumi languages:

* JavaScript/TypeScript: [`@dokploy/pulumi`](https://www.npmjs.com/package/@dokploy/pulumi)
* Python: [`dokploy-pulumi`](https://pypi.org/project/dokploy-pulumi/)
* Go: [`github.com/Dokploy/pulumi-dokploy/sdk/go/dokploy`](https://pkg.go.dev/github.com/Dokploy/pulumi-dokploy/sdk/go/dokploy)
* .NET: [`Dokploy.Pulumi`](https://www.nuget.org/packages/Dokploy.Pulumi)

The provider plugin is downloaded from the
[GitHub releases](https://github.com/Dokploy/pulumi-dokploy/releases) the first time a program uses it.
To install it by hand:

```bash
pulumi plugin install resource dokploy <version> --server github://api.github.com/Dokploy/pulumi-dokploy
```

## Configuration

Create an API key in Dokploy under Settings > Profile > API/CLI. An owner or admin key is recommended;
resources that work with less privileged roles say so in their documentation.

| Option | Environment variable | Required | Description |
|---|---|---|---|
| `dokploy:url` | `DOKPLOY_URL` | Yes | Dokploy URL, for example `https://dokploy.example.com`. |
| `dokploy:apiKey` | `DOKPLOY_API_KEY` | Yes | Dokploy API key. Store it as a secret. |
| `dokploy:maxRequestsPerMinute` | | No | Client-side rate limit. Unlimited by default on self-hosted Dokploy and 240 on Dokploy Cloud. Set 0 to disable. |

```bash
pulumi config set dokploy:url https://dokploy.example.com
pulumi config set --secret dokploy:apiKey <key>
```

One provider configuration manages one organization: the one the API key belongs to. To manage several
organizations, create one explicit `dokploy.Provider` per API key.

## State and secrets

The state holds env variables, passwords and keys. Use a backend with encryption at rest and a secrets
provider (Pulumi Cloud, or a self-managed backend with `awskms`, `azurekeyvault`, `gcpkms`, `hashivault`
or a passphrase).

Write-only attributes (those ending in `Wo`) are kept in the state encrypted as secrets, and Pulumi shows
no diff when they change: bump the matching `WoVersion` attribute to apply a new value.

## Timeouts

`customTimeouts` has no effect on this provider. Resources that deploy accept a `deployTimeout`
attribute (a Go duration such as `15m`); on timeout the deploy keeps running on the server.
