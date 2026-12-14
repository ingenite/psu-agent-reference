# Public demo

You can try the example apps without installing anything at
<https://par.ingenite.dev>. This page explains how that site is put together, so
you can judge what it shows and copy the parts that suit you.

## What you can and can't reach

The home page links to the four example apps and back to this project. Everything
else, including the admin console, the login page and the Management API, is
unreachable from the internet. Unknown addresses send you back to the home page.
All data is synthetic. The project's
[security policy](https://github.com/ingenite/psu-agent-reference/blob/main/SECURITY.md)
explains what telemetry the site collects and how to report a problem.

## How it is built

| Piece | Choice | Why |
| --- | --- | --- |
| Server | PSU in a container on a small Linux host | Easy to rebuild and upgrade by changing one image tag |
| Content | Pulled from this repository's `main` branch, pull-only | Every change is reviewed in a pull request first (ADR-0005) |
| Login and roles | Stored in the server's database | Each server keeps its own security rules (ADR-0011) |
| Database | SQLite | One small server; the [[Benchmark Results]] show it is enough |
| Modules | Built into the container image, pinned | Git sync does not deliver modules |
| Way in | An outbound Cloudflare Tunnel | No inbound ports are open to the internet |
| Edge rules | A path allow-list, a matching WAF rule, a redirect and a rate limit | Only the public apps are exposed, even if one layer is misconfigured |
| Telemetry | PSU's OpenTelemetry plugin sending to a separate container | Metrics and traces without exposing a dashboard |

PSU itself listens only on the host's loopback address. The tunnel connector is the
only thing that talks to it.
