#!/usr/bin/env bash
# Stage 4: the one deploy command. Same script in CI and in the local demo.
#
#   helm-deploy.sh <env-dir> <release> <namespace> <chart-ref>
#
#   env-dir    folder holding version.yaml and values.yaml (e.g. production)
#   chart-ref  oci://ghcr.io/our-org/charts/acme-pilot, or a local .tgz / folder
#
# Reads `chart:` and `digest:` from <env-dir>/version.yaml, upgrades with automatic
# rollback on failure, and prints a final line `RESULT=<ok|rolled-back>` for the deploy log.
set -euo pipefail

env_dir=$1 release=$2 namespace=$3 chart_ref=$4
timeout=${DEPLOY_TIMEOUT:-10m}

# Everything after the first "key:" (a digest itself contains a colon).
field() { sed -n "s/^$1:[[:space:]]*//p" "$env_dir/version.yaml" | tr -d "\"'" | head -1; }
chart=$(field chart)
digest=$(field digest)
[ -n "$chart" ] || { echo "no chart: in $env_dir/version.yaml" >&2; exit 2; }

# Helm 4 renamed --atomic to --rollback-on-failure. Use whichever this Helm has.
if helm upgrade --help 2>/dev/null | grep -q -- '--rollback-on-failure'; then
  rollback_flag=--rollback-on-failure
else
  rollback_flag=--atomic
fi

version_args=()
case "$chart_ref" in oci://*) version_args=(--version "$chart") ;; esac
digest_args=()
[ -n "$digest" ] && digest_args=(--set-string "image.digest=$digest")

echo "Deploying $release chart=$chart digest=${digest:-none} to ns/$namespace ($rollback_flag, timeout $timeout)"
set +e
# ${a[@]+"${a[@]}"} keeps empty arrays safe under set -u on macOS's bash 3.2.
helm upgrade --install "$release" "$chart_ref" ${version_args[@]+"${version_args[@]}"} \
  -f "$env_dir/values.yaml" ${digest_args[@]+"${digest_args[@]}"} \
  --namespace "$namespace" --create-namespace \
  "$rollback_flag" --wait --timeout "$timeout"
rc=$?
set -e

if [ $rc -eq 0 ]; then
  echo "RESULT=ok"
else
  echo "Upgrade failed; Helm restored the previous release." >&2
  echo "RESULT=rolled-back"
  exit 1
fi
