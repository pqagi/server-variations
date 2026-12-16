# Variations

Each variation is the same QuantOS host expressed against a different
provider's physics: price, interruption risk, addressing, and how machines
are created and destroyed. The front end (Caddy, Go, or both) and the Go
back end proxying stay constant in shape; only the provisioning and the
network edges change.

## VPS / mini VM

- One bare machine, rented monthly. The quantos-p1 shape (e2-micro class).
- Cheapest stable home. No elasticity; the host is a pet with a name.
- Caddy fronts by default: automatic TLS, reverse proxy to Go services on
  localhost ports.
- Go-only variant drops Caddy: the Go front end client terminates TLS and
  proxies. One binary fewer to run, more code to own.
- Mirror pulls from GitHub on request only (`qos-mirror`); no timer,
  no automated push or pull (ruling 2026-12-16).

## AWS

- EC2, with spot instances as the cost lever and on-demand as the floor.
- Elastic IP or a load balancer as the stable entry; instances behind it
  are replaceable.
- Security groups express the port contract (80/443 in, service ports
  localhost only).
- Bash must handle: instance launch from a template, user-data bootstrap,
  tag-based discovery for the proxy layer.

## GCE

- Compute Engine, spot/preemptible VMs as the cost lever.
- Same shape as quantos-p1's home, so the variation is the most proven.
- External IP can be ephemeral behind a forwarding rule; the entry point
  must not depend on one VM's address.
- Bash must handle: instance template, startup script bootstrap, metadata
  driven config.

## Spot orchestrator (custom)

- The high availability / cost allocation variation. A small Go
  orchestrator keeps N spot hosts alive across providers (AWS + GCE +
  bare VPS), replacing interrupted hosts before the entry notices.
- Entry is a Go front end client (or Caddy) on the cheapest stable host;
  it proxies to whichever back ends are currently healthy.
- Health is a contract: each host serves /health; the proxy layer routes
  only to healthy mirrors. Every mirror is identical because every mirror
  comes from the same GitHub source.
- Cost allocation readiness: hosts are labelled by provider, price class
  and role, so spend can be read per role and shifted between providers
  without rearchitecting.

## Front end choices (apply to every variation)

- **Caddy**: TLS, static file serving, reverse proxy. Config is a file,
  mirrored from GitHub like everything else.
- **Go front end client**: one binary owns TLS, routing and proxying;
  routing logic can be QuantOS-aware (URL template orchestration happens
  here).
- **Both**: Caddy at the edge for TLS and statics, Go behind it for
  orchestrated routes and proxying. The current quantos.one shape.
