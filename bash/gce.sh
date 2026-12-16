#!/usr/bin/env bash
# gce.sh — GCE variation.
# The QuantOS GCE host already exists (quantos-p1, domain already pointed
# at it) and is REBUILT IN PLACE: fresh disk, full autopilot install,
# downtime accepted — if a run fails, fix and run it again on the same
# machine. Provisioning a parallel machine is not part of this variation.
# Run ON the host:  sudo ./gce.sh   (or use ../install.sh)
set -euo pipefail
export VARIATION="gce"
export DOMAIN="${DOMAIN:-quantos.one}"
cd "$(dirname "$0")"
# shellcheck source=common.sh
. ./common.sh
main
