#!/usr/bin/env bash
# gce.sh — GCE variation.
# Provisioning (instance template, spot/preemptible VMs, startup script)
# happens here first; then the shared bootstrap runs on the host.
# Status: skeleton. quantos-p1 already lives in GCE, so this variation
# documents the proven home first.
set -euo pipefail
export VARIATION="gce"

provision() {
  echo "TODO: create or identify the instance from the template"
  echo "TODO: startup script carries the config; bootstrap runs common.sh"
  echo "TODO: entry address must not depend on one VM's ephemeral IP"
}

provision
