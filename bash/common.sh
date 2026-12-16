#!/usr/bin/env bash
# common.sh — shared autopilot steps for every QuantOS server variation.
# Sourced by the per-variation entry scripts after they set their config.
# Contract: config arrives as environment variables (see docs/installer.md).
# The whole run is one autopilot: install, mirror, configure, certify,
# verify. If it fails, fix and run it again — every step is idempotent.
set -euo pipefail

: "${DOMAIN:?DOMAIN is required}"
: "${GITHUB_OWNER:=pqagi}"
: "${GITHUB_BRANCH:=main}"
: "${FRONTEND:=caddy}"
: "${ROLE:=mirror}"
# Repos that make up the global lane on this host, space separated.
: "${MIRROR_REPOS:=QuantOS server-variations}"

GO_VERSION="1.23.4"
CADDY_VERSION="2.8.4"

QOS_USER="quantos"
QOS_ROOT="/srv/quantos"
MIRROR_DIR="${QOS_ROOT}/mirror"
CONFIG_DIR="${QOS_ROOT}/config"
REPORT_FILE="${QOS_ROOT}/install-report.txt"

log() { printf '%s %s\n' "$(date -u +%FT%TZ)" "$*"; }
as_root() { if [ "$(id -u)" -eq 0 ]; then "$@"; else sudo "$@"; fi; }
as_user() { local u="$1"; shift; if [ "$(id -u)" -eq 0 ]; then runuser -u "${u}" -- "$@"; else sudo -u "${u}" "$@"; fi; }

install_base_packages() {
  log "install: base packages"
  as_root apt-get update
  as_root apt-get install -y git curl ca-certificates debian-keyring \
    debian-archive-keyring apt-transport-https
}

install_go() {
  if [ -x /usr/local/go/bin/go ] && /usr/local/go/bin/go version | grep -q "go${GO_VERSION}"; then
    log "skip: Go ${GO_VERSION} already installed"
    return
  fi
  log "install: Go ${GO_VERSION}"
  local tgz="go${GO_VERSION}.linux-amd64.tar.gz"
  curl -fsSL "https://go.dev/dl/${tgz}" -o "/tmp/${tgz}"
  as_root rm -rf /usr/local/go
  as_root tar -C /usr/local -xzf "/tmp/${tgz}"
  as_root ln -sf /usr/local/go/bin/go /usr/local/bin/go
  /usr/local/go/bin/go version
}

install_caddy() {
  if [ "${FRONTEND}" = "go" ]; then log "skip: Caddy (FRONTEND=go)"; return; fi
  if command -v caddy >/dev/null && caddy version | grep -q "v${CADDY_VERSION}"; then
    log "skip: Caddy ${CADDY_VERSION} already installed"
    return
  fi
  log "install: Caddy ${CADDY_VERSION}"
  local tgz="caddy_${CADDY_VERSION}_linux_amd64.tar.gz"
  curl -fsSL "https://github.com/caddyserver/caddy/releases/download/v${CADDY_VERSION}/${tgz}" -o "/tmp/${tgz}"
  tar -xzf "/tmp/${tgz}" -C /tmp caddy
  as_root install -m 0755 /tmp/caddy /usr/bin/caddy
  as_root groupadd --system caddy 2>/dev/null || true
  as_root useradd --system --gid caddy --home /var/lib/caddy \
    --shell /usr/sbin/nologin caddy 2>/dev/null || true
  as_root mkdir -p /var/lib/caddy /etc/caddy
  as_root chown caddy:caddy /var/lib/caddy
  caddy version
}

create_layout() {
  log "layout: ${QOS_ROOT}"
  as_root useradd --system --home "${QOS_ROOT}" "${QOS_USER}" 2>/dev/null || true
  as_root mkdir -p "${MIRROR_DIR}" "${CONFIG_DIR}" "${QOS_ROOT}/logs"
  as_root chown -R "${QOS_USER}:" "${QOS_ROOT}"
}

mirror_from_github() {
  local repo url dest
  for repo in ${MIRROR_REPOS}; do
    url="https://github.com/${GITHUB_OWNER}/${repo}.git"
    dest="${MIRROR_DIR}/${repo}"
    log "mirror: ${url} @ ${GITHUB_BRANCH} -> ${dest}"
    if [ -d "${dest}/.git" ]; then
      as_user "${QOS_USER}" git -C "${dest}" fetch origin "${GITHUB_BRANCH}"
      as_user "${QOS_USER}" git -C "${dest}" reset --hard "origin/${GITHUB_BRANCH}"
    else
      as_user "${QOS_USER}" git clone --branch "${GITHUB_BRANCH}" "${url}" "${dest}"
    fi
    # The repos are owned by the service user; other readers (the
    # installer user, root) need a safe.directory exception or git
    # refuses with "dubious ownership".
    git config --global --get-all safe.directory 2>/dev/null | grep -qx "${dest}" || \
      git config --global --add safe.directory "${dest}"
    as_root git config --global --get-all safe.directory 2>/dev/null | grep -qx "${dest}" || \
      as_root git config --global --add safe.directory "${dest}" || true
    git -C "${dest}" rev-parse HEAD | as_root tee "${QOS_ROOT}/mirror-${repo}-commit.txt" >/dev/null
  done
}

install_mirror_tool() {
  # Mirroring is ON REQUEST ONLY (ruling 2026-12-16): no timer, no
  # automated push or pull anywhere. This installs the pull command
  # and a oneshot service that runs only when someone starts it:
  #   sudo qos-mirror            (or: sudo systemctl start qos-mirror)
  log "configure: mirror pull command (on request only, no timer)"
  as_root tee /usr/local/bin/qos-mirror >/dev/null <<EOF
#!/usr/bin/env bash
set -euo pipefail
for repo in ${MIRROR_REPOS}; do
  dest="${MIRROR_DIR}/\${repo}"
  git -C "\${dest}" fetch origin "${GITHUB_BRANCH}"
  git -C "\${dest}" reset --hard "origin/${GITHUB_BRANCH}"
done
EOF
  as_root chmod 0755 /usr/local/bin/qos-mirror
  as_root tee /etc/systemd/system/qos-mirror.service >/dev/null <<EOF
[Unit]
Description=QuantOS mirror pull from GitHub (on request only)
After=network-online.target
[Service]
Type=oneshot
User=${QOS_USER}
ExecStart=/usr/local/bin/qos-mirror
EOF
  # Remove any timer a previous version installed, and make sure a
  # stray enabled timer is stopped: automated pulling stays off.
  as_root rm -f /etc/systemd/system/qos-mirror.timer
  as_root systemctl disable --now qos-mirror.timer 2>/dev/null || true
  as_root systemctl daemon-reload
}

check_dns() {
  # DNS is configured at the registrar, outside this host. The autopilot
  # asserts it: DOMAIN must resolve to this host's external address, or
  # the HTTPS certificate cannot be issued. Fail loudly, never silently.
  log "check: DNS for ${DOMAIN}"
  local ext_ip dns_ip
  ext_ip="$(curl -fsS https://api.ipify.org || true)"
  dns_ip="$(getent hosts "${DOMAIN}" | awk '{print $1}' | head -1 || true)"
  log "check: external IP=${ext_ip:-unknown} DNS=${dns_ip:-unresolved}"
  if [ -z "${ext_ip}" ] || [ "${ext_ip}" != "${dns_ip}" ]; then
    log "FAIL: ${DOMAIN} does not resolve to this host (${ext_ip:-unknown} != ${dns_ip:-unresolved})"
    log "Fix the DNS A record at the registrar, then run the installer again."
    return 1
  fi
  log "check: DNS OK"
}

configure_frontend() {
  if [ "${FRONTEND}" = "go" ]; then
    log "TODO: Go front end config (FRONTEND=go is not part of autopilot v1)"
    return
  fi
  log "configure: Caddy for ${DOMAIN} (automatic HTTPS issues the certificate)"
  as_root tee /etc/caddy/Caddyfile >/dev/null <<EOF
${DOMAIN} {
	root * ${MIRROR_DIR}/QuantOS
	file_server
	respond /health "ok" 200
	encode gzip
}
EOF
  as_root tee /etc/systemd/system/caddy.service >/dev/null <<'EOF'
[Unit]
Description=Caddy
After=network-online.target
Wants=network-online.target
[Service]
Type=notify
User=caddy
Group=caddy
ExecStart=/usr/bin/caddy run --environ --config /etc/caddy/Caddyfile
ExecReload=/usr/bin/caddy reload --config /etc/caddy/Caddyfile --force
AmbientCapabilities=CAP_NET_BIND_SERVICE
LimitNOFILE=1048576
[Install]
WantedBy=multi-user.target
EOF
  as_root systemctl daemon-reload
  as_root systemctl enable --now caddy
  # Certificate issuance is Caddy's automatic HTTPS on first request for
  # the domain; give it a moment, then verification proves it.
  sleep 3
  curl -fsS "https://${DOMAIN}/health" >/dev/null 2>&1 || true
}

verify_host() {
  log "verify: health, mirrored page, TLS"
  local ok=1
  if curl -fsS "https://${DOMAIN}/health" | grep -q '^ok$'; then
    log "verify: /health OK"
  else log "verify: /health FAILED"; ok=0; fi
  if curl -fsS "https://${DOMAIN}/Base/ht.html" >/dev/null; then
    log "verify: mirrored QuantOS content OK"
  else log "verify: mirrored content FAILED"; ok=0; fi
  # Both checks above run over HTTPS, so a pass also proves the TLS
  # certificate is issued and valid. (The site root itself may 404
  # until the repo grows an index page; that is not a failure.)
  [ "${ok}" -eq 1 ] && log "verify: HTTPS serving OK (certificate valid)"
  [ "${ok}" -eq 1 ] || { log "verify: FAILED — fix and run the installer again"; return 1; }
  log "verify: all checks passed"
}

write_report() {
  log "report: ${REPORT_FILE}"
  {
    echo "domain=${DOMAIN}"
    echo "variation=${VARIATION:-unknown}"
    echo "frontend=${FRONTEND}"
    echo "role=${ROLE}"
    for repo in ${MIRROR_REPOS}; do
      echo "mirror_${repo}=$(cat "${QOS_ROOT}/mirror-${repo}-commit.txt" 2>/dev/null || echo none)"
    done
    echo "installed_at=$(date -u +%FT%TZ)"
  } | as_root tee "${REPORT_FILE}" >/dev/null
}

main() {
  install_base_packages
  install_go
  install_caddy
  create_layout
  mirror_from_github
  install_mirror_tool
  check_dns
  configure_frontend
  verify_host
  write_report
  log "done"
}
