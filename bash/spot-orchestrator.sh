#!/usr/bin/env bash
# spot-orchestrator.sh — custom spot instance orchestrator variation.
# A small Go orchestrator keeps N interchangeable spot mirrors alive
# across providers and replaces interrupted hosts. This script installs
# the orchestrator role; per-host installs use the provider variations.
# Status: skeleton. The orchestrator itself is Go; bash only installs it.
set -euo pipefail
export VARIATION="spot"
export ROLE="orchestrator"

echo "TODO: install the Go orchestrator binary from the mirrored repo"
echo "TODO: render orchestrator config: providers, price classes, host counts per role"
echo "TODO: health contract: route only to mirrors answering /health"
