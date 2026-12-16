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

## Phases (every variation, in order)

1. **Provision** (provider-specific, lives in the variation's bash):
   create or identify the machine, open the port contract, attach the
   stable entry address where the provider supports one.
2. **Bootstrap**: base packages, Go toolchain, Caddy if FRONTEND asks for
   it, a `quantos` service user, directory layout.
3. **Mirror**: clone GITHUB_REPO, lay the file system out in the served
   shape, install the mirror timer (pull, verify, swap).
4. **Configure**: render the front end config from DOMAIN and ROLE;
   render systemd units for the Go services and the mirror timer.
5. **Verify**: /health answers, the front end serves the mirrored base
   page, a template-orchestrated URL composes, TLS is valid. The install
   is not done until verify passes; a failed verify leaves the machine
   serving nothing rather than serving something wrong.
6. **Report**: one summary block (host, variation, front end, mirror
   commit, verify results) written to a local report file and printed.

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
