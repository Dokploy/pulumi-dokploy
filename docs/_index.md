---
title: Dokploy
meta_desc: Manage Dokploy projects, environments and services with Pulumi.
layout: package
---

The Dokploy provider manages resources of a [Dokploy](https://dokploy.com) instance, self-hosted or
Dokploy Cloud. It is bridged from the official
[Terraform provider](https://github.com/Dokploy/terraform-provider-dokploy). The provider must be
configured with the URL of the instance and an API key before it can be used.

## Example

{{< chooser language "typescript,python,go,csharp" >}}
{{% choosable language typescript %}}

```typescript
import * as dokploy from "@dokploy/pulumi";

const shop = new dokploy.Project("shop", {
    name: "shop",
    env: { FEATURE_FLAG: "on" },
});

const staging = new dokploy.Environment("staging", {
    projectId: shop.id,
    name: "staging",
    env: { UPSTREAM: "${{project.FEATURE_FLAG}}" },
});

export const organization = dokploy.getOrganizationOutput().name;
```

{{% /choosable %}}
{{% choosable language python %}}

```python
import pulumi
import dokploy_pulumi as dokploy

shop = dokploy.Project("shop", name="shop", env={"FEATURE_FLAG": "on"})

staging = dokploy.Environment(
    "staging",
    project_id=shop.id,
    name="staging",
    env={"UPSTREAM": "${{project.FEATURE_FLAG}}"},
)

pulumi.export("organization", dokploy.get_organization_output().name)
```

{{% /choosable %}}
{{% choosable language go %}}

```go
package main

import (
	"github.com/Dokploy/pulumi-dokploy/sdk/go/dokploy"
	"github.com/pulumi/pulumi/sdk/v3/go/pulumi"
)

func main() {
	pulumi.Run(func(ctx *pulumi.Context) error {
		shop, err := dokploy.NewProject(ctx, "shop", &dokploy.ProjectArgs{
			Name: pulumi.String("shop"),
			Env:  pulumi.StringMap{"FEATURE_FLAG": pulumi.String("on")},
		})
		if err != nil {
			return err
		}
		_, err = dokploy.NewEnvironment(ctx, "staging", &dokploy.EnvironmentArgs{
			ProjectId: shop.ID(),
			Name:      pulumi.String("staging"),
			Env:       pulumi.StringMap{"UPSTREAM": pulumi.String("${{project.FEATURE_FLAG}}")},
		})
		return err
	})
}
```

{{% /choosable %}}
{{% choosable language csharp %}}

```csharp
using System.Collections.Generic;
using Pulumi;
using Dokploy.Pulumi;

return await Deployment.RunAsync(() =>
{
    var shop = new Project("shop", new()
    {
        Name = "shop",
        Env = { { "FEATURE_FLAG", "on" } },
    });

    var staging = new Dokploy.Pulumi.Environment("staging", new()
    {
        ProjectId = shop.Id,
        Name = "staging",
        Env = { { "UPSTREAM", "${{project.FEATURE_FLAG}}" } },
    });
});
```

{{% /choosable %}}
{{< /chooser >}}
