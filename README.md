# Server Variations (working title)

Second QuantOS project. Documents every supported server variation and carries
the bash for each, plus the preconfigured installer that turns a bare machine
into a QuantOS host.

Decided 2026-12-16 (CanDo):

- GitHub is primary for global memory and source. A QuantOS server is a
  **mirror from GitHub**, never the origin.
- The whole project is forkable and hostable on different domains/servers.
- Personal and Inner circle memories never live here. They live on Google
  Drive and local files. This project carries the global lane only.
- SQL is throttled at this stage. The server file system, mirrored from
  GitHub, is the store.

## Layout

    README.md                  this file: the variation matrix and the rules
    docs/
      variations.md            each variation described: shape, cost, use
      installer.md             installer architecture and phase contract
    bash/
      common.sh                shared steps every variation runs
      vps-minivm.sh            bare VPS / mini VM (the quantos-p1 shape)
      aws.sh                   AWS variation
      gce.sh                   GCE variation
      spot-orchestrator.sh     custom spot instance orchestrator
    installer/
      (built artefacts land here once the design settles)

## Variation matrix

| Variation        | Front end      | Back end        | Notes                                  |
|------------------|----------------|-----------------|----------------------------------------|
| VPS / mini VM    | Caddy          | Go services     | Single host, lowest cost, the default  |
| VPS / mini VM    | Go             | Go services     | No Caddy; Go serves and proxies        |
| AWS              | Caddy and/or Go| Go services     | Elastic IPs, security groups, spot mix |
| GCE              | Caddy and/or Go| Go services     | Preemptible/spot VMs, same shape as p1 |
| Spot orchestrator| Go             | Go services     | Many cheap spot hosts behind one entry |

## Rules for every variation

- Install from GitHub, mirror the file system, verify, then serve.
- Front end is a choice (Caddy, Go, or both), back end proxying is Go.
- No personal or inner-circle data on the host. Global lane only.
- No vault processes on the web server.
- Every variation must be installable by one entry command plus a config
  file. No interactive steps after launch.

## Licence

Status: in active development. Licensed under the PolyForm
Noncommercial License 1.0.0 (see LICENSE): use and replication are
welcome for noncommercial purposes; commercial use requires the
author's permission. The full QuantOS licence is being designed and
will supersede this one for future versions.
