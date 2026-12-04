PACK := dokploy
ORG := Dokploy
PROJECT := github.com/$(ORG)/pulumi-$(PACK)
PROVIDER_PATH := provider
VERSION_PATH := $(PROVIDER_PATH)/pkg/version.Version
CODEGEN := pulumi-tfgen-$(PACK)
PROVIDER := pulumi-resource-$(PACK)
UPSTREAM_MODULE := github.com/Dokploy/terraform-provider-dokploy
WORKING_DIR := $(shell pwd)
PYTHON ?= python3
PULUMI ?= pulumi
CONVERTER_VERSION := 1.4.0

PROVIDER_VERSION ?= 0.1.0-alpha.0+dev
ifeq ($(shell echo $(PROVIDER_VERSION) | cut -c1),v)
$(error PROVIDER_VERSION should not start with a "v")
endif

LDFLAGS_PROJ_VERSION := -X $(PROJECT)/$(VERSION_PATH)=$(PROVIDER_VERSION)
LDFLAGS := $(LDFLAGS_PROJ_VERSION) -s -w

GEN_ENVS := PULUMI_HOME=$(WORKING_DIR)/.pulumi PULUMI_CONVERT=1 PULUMI_CONVERT_EXAMPLES_CACHE_DIR=$(WORKING_DIR)/.pulumi/examples-cache PULUMI_DISABLE_AUTOMATIC_PLUGIN_ACQUISITION=true \
	UPSTREAM_REPO_PATH=$$(cd $(PROVIDER_PATH) && go list -m -f '{{.Dir}}' $(UPSTREAM_MODULE))

_ := $(shell mkdir -p bin .pulumi)

.PHONY: help build codegen converter tfgen schema provider generate generate_sdks build_sdks install_sdks \
	generate_nodejs generate_python generate_go generate_dotnet \
	build_nodejs build_python build_go build_dotnet \
	install_plugin test test_provider lint clean provider_dist upstream_version

help:
	@echo "build           tfgen + provider + build_sdks"
	@echo "tfgen           build the codegen binary and regenerate schema.json"
	@echo "provider        build bin/$(PROVIDER)"
	@echo "generate_sdks   regenerate sdk/{nodejs,python,go,dotnet}"
	@echo "build_sdks      generate and compile every SDK"
	@echo "install_plugin  install bin/$(PROVIDER) as a local Pulumi plugin"
	@echo "provider_dist   cross-compile release tarballs into dist/"
	@echo "test            run the examples smoke tests (needs DOKPLOY_URL/DOKPLOY_API_KEY)"

build: tfgen provider build_sdks

# Always rebuilt (go build caches): upstream changes behind a replace directive
# do not touch any file in this repo.
codegen:
	cd $(PROVIDER_PATH) && go build -o $(WORKING_DIR)/bin/$(CODEGEN) -ldflags "$(LDFLAGS_PROJ_VERSION)" $(PROJECT)/$(PROVIDER_PATH)/cmd/$(CODEGEN)

converter:
	@test -n "$$(ls -d .pulumi/plugins/converter-terraform-v$(CONVERTER_VERSION) 2>/dev/null)" || \
		PULUMI_HOME=$(WORKING_DIR)/.pulumi $(PULUMI) plugin install converter terraform $(CONVERTER_VERSION)

tfgen: schema
schema: codegen converter
	$(GEN_ENVS) ./bin/$(CODEGEN) schema --out provider/cmd/$(PROVIDER)

provider:
	cd $(PROVIDER_PATH) && CGO_ENABLED=0 go build -o $(WORKING_DIR)/bin/$(PROVIDER) -ldflags "$(LDFLAGS)" $(PROJECT)/$(PROVIDER_PATH)/cmd/$(PROVIDER)

generate: schema generate_sdks
generate_sdks: generate_nodejs generate_python generate_go generate_dotnet
build_sdks: build_nodejs build_python build_go build_dotnet

generate_nodejs: codegen converter
	$(GEN_ENVS) ./bin/$(CODEGEN) nodejs --out sdk/nodejs/
	printf "module fake_nodejs_module // Exclude this directory from Go tools\n\ngo 1.17\n" > sdk/nodejs/go.mod

build_nodejs: generate_nodejs
	cd sdk/nodejs && npm install --no-audit --no-fund && npx tsc && \
		cp ../../README.md ../../LICENSE package.json ./bin/

generate_python: codegen converter
	$(GEN_ENVS) ./bin/$(CODEGEN) python --out sdk/python/
	printf "module fake_python_module // Exclude this directory from Go tools\n\ngo 1.17\n" > sdk/python/go.mod
	cp README.md sdk/python/

build_python: generate_python
	cd sdk/python && rm -rf ./bin && mkdir bin && \
		cp -R $$(ls -A | grep -v -e '^bin$$' -e '^venv$$' -e '^go.mod$$') bin/ && \
		$(PYTHON) -m venv venv && ./venv/bin/python -m pip install -q build==1.2.2 && \
		cd bin && ../venv/bin/python -m build .

generate_go: codegen converter
	$(GEN_ENVS) ./bin/$(CODEGEN) go --out sdk/go/

build_go: generate_go
	cd sdk && go mod tidy && go build ./go/...

generate_dotnet: codegen converter
	$(GEN_ENVS) ./bin/$(CODEGEN) dotnet --out sdk/dotnet/
	printf "module fake_dotnet_module // Exclude this directory from Go tools\n\ngo 1.17\n" > sdk/dotnet/go.mod
	echo "$(PROVIDER_VERSION)" > sdk/dotnet/version.txt
	cp assets/logo.png sdk/dotnet/logo.png

build_dotnet: generate_dotnet
	@if command -v dotnet >/dev/null || [ -n "$$CI" ]; then cd sdk/dotnet && dotnet build; \
	else echo "warning: dotnet not found, sdk/dotnet generated but not compiled"; fi

install_sdks: build_nodejs build_python
	cd sdk/nodejs/bin && npm link

install_plugin: provider
	$(PULUMI) plugin rm resource $(PACK) $(PROVIDER_VERSION) --yes >/dev/null 2>&1 || true
	$(PULUMI) plugin install resource $(PACK) $(PROVIDER_VERSION) -f bin/$(PROVIDER)

test:
	PULUMI=$(PULUMI) ./scripts/smoke.sh

test_provider:
	cd $(PROVIDER_PATH) && go test -v -short ./...

lint:
	cd $(PROVIDER_PATH) && go vet ./... && test -z "$$(gofmt -l .)"

upstream_version:
	@cd $(PROVIDER_PATH) && go list -m -f '{{if .Replace}}{{.Replace.Path}}{{else}}{{.Version}}{{end}}' $(UPSTREAM_MODULE)

PLATFORMS := linux-amd64 linux-arm64 darwin-amd64 darwin-arm64 windows-amd64 windows-arm64

provider_dist:
	rm -rf dist && mkdir -p dist
	set -e; for p in $(PLATFORMS); do \
		os=$${p%-*}; arch=$${p#*-}; ext=; [ "$$os" = windows ] && ext=.exe; \
		mkdir -p bin/$$p; \
		(cd $(PROVIDER_PATH) && GOOS=$$os GOARCH=$$arch CGO_ENABLED=0 go build -o $(WORKING_DIR)/bin/$$p/$(PROVIDER)$$ext -ldflags "$(LDFLAGS)" $(PROJECT)/$(PROVIDER_PATH)/cmd/$(PROVIDER)); \
		tar --gzip -cf dist/$(PROVIDER)-v$(PROVIDER_VERSION)-$$p.tar.gz README.md LICENSE -C bin/$$p .; \
	done
	cd dist && shasum -a 256 *.tar.gz > $(PROVIDER)_$(PROVIDER_VERSION)_checksums.txt

clean:
	rm -rf bin dist .pulumi sdk/nodejs/bin sdk/nodejs/node_modules sdk/python/bin sdk/python/venv sdk/dotnet/bin sdk/dotnet/obj
