#!/usr/bin/env bash
# Runs up, an empty preview and destroy for each example against a live Dokploy.
# Needs DOKPLOY_URL and DOKPLOY_API_KEY, the provider plugin installed
# (make install_plugin) and the SDKs built (make build_nodejs build_python).
#
# Usage: scripts/smoke.sh [basic-ts] [basic-py]
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PULUMI="${PULUMI:-pulumi}"
PREFIX="${SMOKE_PREFIX:-iac-e2e-pulumi-$(date +%s)}"
STATE_DIR="${PULUMI_STATE_DIR:-$ROOT/.pulumi-state}"
: "${DOKPLOY_URL:?DOKPLOY_URL is required}"
: "${DOKPLOY_API_KEY:?DOKPLOY_API_KEY is required}"
export PULUMI_CONFIG_PASSPHRASE="${PULUMI_CONFIG_PASSPHRASE:-smoke-test-only}"
export PULUMI_SKIP_UPDATE_CHECK=true

mkdir -p "$STATE_DIR"
"$PULUMI" login "file://$STATE_DIR" >/dev/null

examples=("$@")
[ ${#examples[@]} -eq 0 ] && examples=(basic-ts basic-py)

prepare() {
	case "$1" in
	basic-ts)
		npm install --no-audit --no-fund --silent
		;;
	basic-py)
		[ -d "$ROOT/.venv" ] || { "${PYTHON:-python3}" -m venv "$ROOT/.venv" && "$ROOT/.venv/bin/pip" install -q --upgrade pip; }
		"$ROOT/.venv/bin/pip" install -q -r requirements.txt
		;;
	esac
}

run() {
	local ex="$1" stack="smoke-$1"
	local dir="$ROOT/examples/$ex"
	echo "::: $ex"
	cd "$dir"
	prepare "$ex"
	"$PULUMI" stack init "$stack" --non-interactive >/dev/null 2>&1 || "$PULUMI" stack select "$stack"
	"$PULUMI" config set prefix "$PREFIX-$ex"

	# basic-ts exercises the provider config keys, basic-py the env fallbacks.
	local -a envs=()
	if [ "$ex" = basic-ts ]; then
		"$PULUMI" config set dokploy:url "$DOKPLOY_URL"
		printf '%s' "$DOKPLOY_API_KEY" | "$PULUMI" config set --secret dokploy:apiKey
		envs=(env -u DOKPLOY_URL -u DOKPLOY_API_KEY)
	fi

	local rc=0
	${envs[@]+"${envs[@]}"} "$PULUMI" up --yes --skip-preview --non-interactive || rc=$?
	if [ $rc -eq 0 ]; then
		"$PULUMI" stack output --json
		${envs[@]+"${envs[@]}"} "$PULUMI" preview --expect-no-changes --non-interactive || rc=$?
	fi
	${envs[@]+"${envs[@]}"} "$PULUMI" destroy --yes --skip-preview --non-interactive || rc=$?
	"$PULUMI" stack rm --yes --force "$stack" >/dev/null || true
	return $rc
}

failed=0
for ex in "${examples[@]}"; do
	if ! (run "$ex"); then
		echo "::: $ex FAILED"
		failed=1
	else
		echo "::: $ex OK"
	fi
done
exit $failed
