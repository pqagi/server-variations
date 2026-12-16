#!/usr/bin/env bash
# aws.sh — AWS variation.
# Provisioning (EC2 launch from template, security groups, elastic IP)
# happens here first; then the shared bootstrap runs on the host.
# Status: skeleton. Provider calls are marked TODO until the account
# and region decisions are made.
set -euo pipefail
export VARIATION="aws"

provision() {
  echo "TODO: launch or identify the EC2 instance (spot mix, on-demand floor)"
  echo "TODO: attach the stable entry address; open 80/443, services localhost only"
  echo "TODO: pass config as user-data; bootstrap runs common.sh on the host"
}

provision
