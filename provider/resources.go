// Copyright 2026, Dokploy.
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

package dokploy

import (
	_ "embed"
	"path"

	pfbridge "github.com/pulumi/pulumi-terraform-bridge/v3/pkg/pf/tfbridge"
	"github.com/pulumi/pulumi-terraform-bridge/v3/pkg/tfbridge"
	"github.com/pulumi/pulumi-terraform-bridge/v3/pkg/tfbridge/tokens"

	upstream "github.com/Dokploy/terraform-provider-dokploy/provider"

	"github.com/Dokploy/pulumi-dokploy/provider/pkg/version"
)

// Published package names. Renaming the Pulumi package itself (PulumiPackage)
// also means renaming the provider/cmd directories and PACK in the Makefile,
// because the plugin binary is pulumi-resource-<PulumiPackage>.
const (
	PulumiPackage = "dokploy"
	NpmPackage    = "@dokploy/pulumi"
	PythonPackage = "dokploy_pulumi"
	DotnetRoot    = "Dokploy"
	DotnetModule  = "Pulumi"
	GoModule      = "github.com/Dokploy/pulumi-dokploy/sdk"
	Repository    = "https://github.com/Dokploy/pulumi-dokploy"
	LogoURL       = "https://raw.githubusercontent.com/Dokploy/pulumi-dokploy/main/assets/logo.png"

	mainMod = "index"
)

//go:embed cmd/pulumi-resource-dokploy/bridge-metadata.json
var metadata []byte

func Provider() tfbridge.ProviderInfo {
	prov := tfbridge.ProviderInfo{
		P:                 pfbridge.ShimProvider(upstream.New(version.Version)()),
		Name:              "dokploy",
		Version:           version.Version,
		DisplayName:       "Dokploy",
		Publisher:         "Dokploy",
		LogoURL:           LogoURL,
		PluginDownloadURL: "github://api.github.com/Dokploy/pulumi-dokploy",
		Description:       "A Pulumi package for managing Dokploy projects, services and infrastructure.",
		Keywords:          []string{"dokploy", "paas", "docker", "self-hosted", "category/infrastructure"},
		License:           "Apache-2.0",
		Homepage:          "https://dokploy.com",
		Repository:        Repository,
		GitHubOrg:         "Dokploy",
		TFProviderLicense: ref(tfbridge.Apache20LicenseType),
		MetadataInfo:      tfbridge.NewProviderMetadata(metadata),
		JavaScript: &tfbridge.JavaScriptInfo{
			PackageName:          NpmPackage,
			RespectSchemaVersion: true,
		},
		Python: &tfbridge.PythonInfo{
			PackageName:          PythonPackage,
			RespectSchemaVersion: true,
			PyProject:            struct{ Enabled bool }{true},
		},
		Golang: &tfbridge.GolangInfo{
			ImportBasePath: path.Join(
				GoModule,
				tfbridge.GetModuleMajorVersion(version.Version),
				"go",
				PulumiPackage,
			),
			GenerateResourceContainerTypes: true,
			GenerateExtraInputTypes:        true,
			RespectSchemaVersion:           true,
		},
		CSharp: &tfbridge.CSharpInfo{
			RootNamespace:        DotnetRoot,
			Namespaces:           map[string]string{PulumiPackage: DotnetModule},
			RespectSchemaVersion: true,
			PackageReferences: map[string]string{
				"Pulumi": "3.*",
			},
		},
	}

	prov.MustComputeTokens(tokens.SingleModule("dokploy_", mainMod, tokens.MakeStandard(PulumiPackage)))
	prov.MustApplyAutoAliases()

	return prov
}

func ref[T any](v T) *T { return &v }
