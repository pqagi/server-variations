#!/usr/bin/env bash
# common.sh — shared bootstrap steps for every QuantOS server variation.
# Sourced by the per-variation scripts after they set their config.
# Contract: config arrives as environment variables (see docs/installer.md).
# Status: skeleton. Steps are ordered and idempotent; provider-specific
# work lives in the variation scripts, never here.
set -euo pipefail

: "${DOMAIN:?DOMAIN is required}"
: "${GITHUB_REPO:?GITHUB_REPO is required}"
: "${GITHUB_BRANCH:=main}"
: "${FRONTEND:=both}"
: "${ROLE:=mirror}"

QOS_USER="quantos"
QOS_ROOT="/srv/quantos"
MIRROR_DIR="${QOS_ROOT}/mirror"
REPORT_FILE="${QOS_ROOT}/install-report.txt"

log() { printf '%s %s\n' "$(date -u +%FT%TZ)" "$*"; }

install_base_packages() {
  log "install: base packages"
  # Debian/Ubuntu shape (quantos-p1 is Debian 12).
  sudo apt-get update
  sudo apt-get install -y git curl ca-certificates
}

install_go() {
  log "install: Go toolchain"
  # TODO: pin a Go version per release; install under /usr/local/go.
  :
}

install_caddy() {
  [ "${FRONTEND}" = "go" ] && { log "skip: Caddy (FRONTEND=go)"; return; }
  log "install: Caddy"
  # TODO: install Caddy; config is rendered in configure_frontend.
  :
}

create_layout() {
  log "layout: ${QOS_ROOT}"
  sudo useradd --system --home "${QOS_ROOT}" "${QOS_USER}" 2>/dev/null || true
  sudo mkdir -p "${MIRROR_DIR}" "${QOS_ROOT}/config" "${QOS_ROOT}/logs"
  sudo chown -R "${QOS_USER}:" "${QOS_ROOT}"
}

mirror_from_github() {
  log "mirror: ${GITHUB_REPO} @ ${GITHUB_BRANCH}"
  if [ -d "${MIRROR_DIR}/.git" ]; then
    sudo -u "${QOS_USER}" git -C "${MIRROR_DIR}" fetch origin "${GITHUB_BRANCH}"
    sudo -u "${QOS_USER}" git -C "${MIRROR_DIR}" reset --hard "origin/${GITHUB_BRANCH}"
  else
    sudo -u "${QOS_USER}" git clone --branch "${GITHUB_BRANCH}" "${GITHUB_REPO}" "${MIRROR_DIR}"
  fi
  sudo -u "${QOS_USER}" git -C "${MIRROR_DIR}" rev-parse HEAD > "${QOS_ROOT}/mirror-commit.txt"
}

configure_frontend() {
  log "configure: front end (${FRONTEND}) for ${DOMAIN}"
  # TODO: render Caddyfile and/or Go front end config from DOMAIN + ROLE.
  # TODO: install systemd units for services and the mirror timer.
  :
}

verify_host() {
  log "verify: health, base page, orchestrated URL, TLS"
  # TODO: curl /health; fetch the base page; compose one ht/he/bo/fo URL;
  # check the TLS certificate. Fail the install if any check fails.
  :
}

write_report() {
  log "report: ${REPORT_FILE}"
  {
    echo "domain=${DOMAIN}"
    echo "variation=${VARIATION:-unknown}"
    echo "frontend=${FRONTEND}"
    echo "role=${ROLE}"
    echo "mirror_commit=$(cat "${QOS_ROOT}/mirror-commit.txt" 2>/dev/null || echo none)"
  } | sudo tee "${REPORT_FILE}" >/dev/null
}

main() {
  install_base_packages
  install_go
  install_caddy
  create_layout
  mirror_from_github
  configure_frontend
  verify_host
  write_report
  log "done"
}
