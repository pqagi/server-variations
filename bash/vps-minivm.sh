#!/usr/bin/env bash
# vps-minivm.sh — bare VPS / mini VM variation (the quantos-p1 shape).
# The machine already exists; this script starts at bootstrap.
# Usage: DOMAIN=... GITHUB_REPO=... FRONTEND=both ./vps-minivm.sh
set -euo pipefail
export VARIATION="vps-minivm"
cd "$(dirname "$0")"
# shellcheck source=common.sh
. ./common.sh
main
