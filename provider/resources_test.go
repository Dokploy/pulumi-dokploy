package dokploy

import (
	"context"
	"testing"

	shim "github.com/pulumi/pulumi-terraform-bridge/v3/pkg/tfshim"

	"github.com/Dokploy/pulumi-dokploy/provider/pkg/version"
)

func TestProviderMapsEveryUpstreamItem(t *testing.T) {
	version.Version = "0.0.1"
	p := Provider()
	if err := p.Validate(context.Background()); err != nil {
		t.Fatal(err)
	}
	p.P.ResourcesMap().Range(func(name string, _ shim.Resource) bool {
		if _, ok := p.Resources[name]; !ok {
			t.Errorf("resource %s has no Pulumi token", name)
		}
		return true
	})
	p.P.DataSourcesMap().Range(func(name string, _ shim.Resource) bool {
		if _, ok := p.DataSources[name]; !ok {
			t.Errorf("data source %s has no Pulumi token", name)
		}
		return true
	})
}
