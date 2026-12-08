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

## User environment

`peter`'s tools, settings and user services are in `home/peter.nix`, through home-manager as a NixOS module (`modules/user.nix`). One generation holds the machine and the user environment.

- **Claude Code** comes from nixpkgs-unstable (nixpkgs keeps up with Claude Code releases; 26.11 is one release behind). Its self-updater is off (`DISABLE_AUTOUPDATER=1`): updates come through `flake.lock` pull requests.
- **Remote control** is the user service `claude-remote-control`: `claude remote-control --name cuttlefish`, `Restart=always`. Linger is on for `peter`, so it starts at boot without a login.
- It runs in `~/Projects`, not `~`: Claude Code never saves trust for a home directory, so a headless start in `~` fails with "Workspace not trusted". `~/Projects` is trusted once, interactively, and the trust is kept in `~/.claude.json`. Sessions can still work in any directory.
- **Logins are state, not Nix**: `~/.claude/.credentials.json`, `~/.claude.json`, `~/.config/gh/hosts.yml`. They are restored from backup at install, or created by one login.
- **Other tools**: git (with gh as credential helper), gh, direnv with nix-direnv, tmux (with the per-host status color), ripgrep, fd, jq, nvd. `programs.nix-ld` lets prebuilt Linux binaries run.
- A deploy that changes the remote-control unit restarts it. Remote sessions keep their state on disk and reconnect.

## To design later

- Sandboxing for each service: users, `ProtectHome`, `ProtectSystem`
- Tailnet exposure for each service
- Secrets for each service
- Ollama and OpenClaw details
- Resource limits: memory, GPU and VRAM
