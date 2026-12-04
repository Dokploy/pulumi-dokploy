package main

import (
	"context"
	_ "embed"

	"github.com/pulumi/pulumi-terraform-bridge/v3/pkg/pf/tfbridge"

	dokploy "github.com/Dokploy/pulumi-dokploy/provider"
)

//go:embed schema.json
var pulumiSchema []byte

func main() {
	tfbridge.Main(context.Background(), "dokploy", dokploy.Provider(), tfbridge.ProviderMetadata{PackageSchema: pulumiSchema})
}
