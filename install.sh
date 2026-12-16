#!/usr/bin/env bash
# install.sh — the one autopilot entry point.
# Run ON the target host, as root or with sudo available:
#
#   sudo bash install.sh
#
# (bash explicitly: files arrive from GitHub without the executable
# bit, so ./install.sh cannot be relied on.)
#
# Defaults target quantos.one on the existing GCE host. Override by
# environment: DOMAIN, FRONTEND, GITHUB_OWNER, MIRROR_REPOS.
# The run installs everything, mirrors from GitHub, asserts DNS,
# issues the HTTPS certificate through Caddy's automatic HTTPS, and
# verifies. If it fails, fix the cause and run it again.
set -euo pipefail
export DOMAIN="${DOMAIN:-quantos.one}"
export FRONTEND="${FRONTEND:-caddy}"
export VARIATION="${VARIATION:-gce}"
cd "$(dirname "$0")/bash"
# shellcheck source=common.sh
. ./common.sh
main
