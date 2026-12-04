package main

import (
	"os"

	"github.com/pulumi/pulumi-terraform-bridge/v3/pkg/pf/tfgen"

	dokploy "github.com/Dokploy/pulumi-dokploy/provider"
)

func main() {
	info := dokploy.Provider()
	// The bridge locates upstream docs with `go mod download`, which fails for
	// a module behind a replace directive; the Makefile passes the resolved dir.
	info.UpstreamRepoPath = os.Getenv("UPSTREAM_REPO_PATH")
	tfgen.Main("dokploy", info)
}
