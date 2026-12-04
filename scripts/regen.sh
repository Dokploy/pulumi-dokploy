#!/usr/bin/env bash
# Regenerates schema, provider binary and every SDK from the Terraform provider.
#
#   scripts/regen.sh           use the local checkout (replace directive, default
#                              ../terraform-provider-dokploy, override with TF_PROVIDER_DIR)
#   scripts/regen.sh 1.2.3     pin the released module v1.2.3 and drop the replace
#
# Set INSTALL_PLUGIN=0 to skip installing the plugin into PULUMI_HOME.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
MODULE=github.com/Dokploy/terraform-provider-dokploy
VERSION="${1:-}"
VERSION="${VERSION#v}"

cd "$ROOT/provider"
if [ -n "$VERSION" ]; then
	go mod edit -dropreplace="$MODULE"
	go get "$MODULE@v$VERSION"
else
	TF_PROVIDER_DIR="${TF_PROVIDER_DIR:-$ROOT/../terraform-provider-dokploy}"
	[ -f "$TF_PROVIDER_DIR/go.mod" ] || { echo "no Terraform provider at $TF_PROVIDER_DIR" >&2; exit 1; }
	rel="$(python3 -c 'import os,sys; print(os.path.relpath(sys.argv[1], sys.argv[2]))' "$TF_PROVIDER_DIR" "$ROOT/provider")"
	go mod edit -replace="$MODULE=$rel"
fi
go mod tidy

cd "$ROOT"
make tfgen provider build_sdks
if [ "${INSTALL_PLUGIN:-1}" = 1 ]; then
	make install_plugin
fi

echo
echo "Upstream: $(make -s upstream_version)"
git -C "$ROOT" status --short -- provider sdk | head -40 || true
