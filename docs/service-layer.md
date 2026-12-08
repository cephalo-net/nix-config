# Cuttlefish service layer design

Status: stub. Last updated 2026-12-08.

This doc will define how services run on cuttlefish. For now it holds only the requirements that came from [configuration-management.md](configuration-management.md). The full design comes later.

## Service requirements

A deploy can restart any service at any time. Each service must survive this without loss.

- **Durable state.** All state goes in `StateDirectory` (`/var/lib/<service>`). Agents and remote sessions save their progress to disk as they go, and continue after a restart. Nothing that matters lives only in memory or in `/tmp`.
- **Automatic restart.** `Restart=always` with a short `RestartSec`. Set start limits so that a crash loop becomes a failed unit, which the trial health check finds.
- **Clients that retry.** Clients retry with backoff when a dependency restarts. Example: agents that call Ollama, where a model reload can take tens of seconds.
- **Start order.** `After=` and `Wants=` set the order, for example an agent after Ollama. Client retries cover the gap.
- **Health endpoint.** Each service gives a check that the trial health check can call.

## To design later

- The user environment for `peter`: Claude Code, its remote-control service, tools (home-manager)
- Sandboxing for each service: users, `ProtectHome`, `ProtectSystem`
- Tailnet exposure for each service
- Secrets for each service
- Ollama and OpenClaw details
- Resource limits: memory, GPU and VRAM
