# Installer

A fully installable, preconfigured installer: one entry command plus one
config file turns a bare machine into a verified QuantOS host for the
chosen variation.

## Config contract

The installer reads one config file. Nothing else is asked.

    DOMAIN=            public domain this host answers for
    GITHUB_REPO=       source repo (global lane) to mirror
    GITHUB_BRANCH=     branch to mirror
    VARIATION=         vps-minivm | aws | gce | spot
    FRONTEND=          caddy | go | both
    ROLE=              entry | mirror | orchestrator
    CONTACT_EMAIL=     for TLS registration

## Phases (one autopilot run, in order)

The installer is a single autopilot run on the target host:
`sudo bash install.sh` (bash explicitly — files arrive from GitHub
without the executable bit). No step is run by hand. If a run fails,
fix the cause and run it again on the same machine; every step is
idempotent.

1. **Bootstrap**: base packages, pinned Go toolchain, pinned Caddy,
   a `quantos` service user, directory layout.
2. **Mirror**: clone the global-lane repos from GitHub (owner pqagi:
   QuantOS, server-variations), lay the file system out in the served
   shape, and install the on-request pull command (`qos-mirror`).
   Mirroring is on request only — no timer, no automated push or
   pull anywhere (ruling 2026-12-16).
3. **DNS assert**: DNS is configured at the registrar, outside the
   host, so the autopilot asserts it instead: DOMAIN must resolve to
   this host's external address. If it does not, the run fails loudly
   with the fix named, because the certificate cannot be issued
   against a wrong address.
4. **Configure + certify**: render the Caddyfile from DOMAIN and ROLE,
   install the systemd unit, start Caddy. The HTTPS certificate is
   issued by Caddy's automatic HTTPS (ACME) on first request — there
   is no separate certificate step.
5. **Verify**: /health answers over HTTPS, the front end serves
   mirrored QuantOS content, the TLS certificate is valid. The install
   is not done until verify passes.
6. **Report**: one summary block (host, variation, front end, mirror
   commits, install time) written to a local report file and printed.

The GCE variation rebuilds the existing host **in place** (fresh disk,
domain already pointed at it, downtime accepted). Provisioning a
parallel machine is not part of any variation.

## High availability shape

- Entry host is the cheapest stable machine available (never spot).
- Mirrors are interchangeable and disposable; any of them can be lost.
- The proxy layer routes by health, not by address lists edited by hand.
- Losing any single host, including the entry, is a re-provision, not a
  restore: everything needed is in GitHub plus this installer.

## Cost allocation readiness

- Every host carries labels: provider, variation, price class, role.
- The installer writes its labels into the report and into a small
  on-host file, so an orchestrator (or a human) can total spend by role
  and move roles between providers by changing config, not code.

## Not in the installer

- Personal and inner-circle memory. Never installed, never mirrored.
- Secrets beyond TLS registration and repo access for private mirrors.
  No vault processes on the web server.
