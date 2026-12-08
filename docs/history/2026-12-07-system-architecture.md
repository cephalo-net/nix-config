# Cuttlefish system architecture (superseded)

Status: **superseded**. Written 2026-12-07 and 2026-12-08, before the configuration management design. Kept as design history.

What replaced it (see [../README.md](../README.md) for the full decision log):

- **Pull deploys with comin → push deploys with deploy-rs** from GitHub Actions over Tailscale, with a trial before the merge. See [../configuration-management.md](../configuration-management.md).
- **Path-based approval (apps auto-merge, everything else reviewed) → all changes auto-merge** after CI and a trial. Claude effectively has root through commits; the safety comes from checks, trials and rollback.
- **The app module and `apps/` → dropped.** With every change on the same path, a separate sandboxed "app" interface had no purpose. Service design moves to [../service-layer.md](../service-layer.md).
- **home-manager, user environment, sops, OpenClaw, development workflow** → not yet designed in the new layout. The notes below stay useful input for the service layer.

The text below is the document as it stood, lightly reformatted.

---

## Overview

Cuttlefish is a NixOS machine. One flake in git describes the full machine. The machine runs services and apps for devices on the tailnet.

### Principles

- One git repository contains all configuration. `flake.lock` pins all versions.
- Configuration, secrets and state are separate. Configuration is Nix in git. Secrets are sops-encrypted in git. State stays on disk and is never rebuilt.
- All changes go through GitOps. Claude opens a pull request. comin on cuttlefish deploys `main`.
- The files that a change touches decide its approval. Changes to apps and tools merge automatically after checks. All other changes need your review.
- No containers are used. Each service and each app is a system unit with systemd sandboxing and its own Unix user.
- Services and apps bind to `127.0.0.1` only. Tailscale publishes them to the tailnet. The firewall opens no ports on the LAN.
- Each login is done one time per machine. Rebuilds, upgrades and reboots do not remove login state.

### Terms

| Term | Meaning | Examples |
| --- | --- | --- |
| Service | A system unit declared directly in `hosts/`. Changes need your review | tailscaled, Ollama, OpenClaw |
| App | A system unit declared in `apps/` through the app module. The module applies a fixed sandbox. Changes merge automatically | Node apps, harnesses, static sites |
| Tool | A command that you or Claude run interactively. Declared in `home/` | gh, git, node |

## Architecture

The repository is a flake on GitHub with one output, `nixosConfigurations.cuttlefish`. home-manager is a NixOS module in this output. Thus one generation contains the full machine, and one rollback restores it. comin on cuttlefish pulls `main` and runs `nixos-rebuild switch`. Claude works in a clone at `~/config` and changes `main` only through pull requests.

```
~/config                          clone of the GitHub repository
├── flake.nix / flake.lock        pinned nixpkgs, home-manager, sops-nix, comin
├── .sops.yaml                    keys that can decrypt each secret
├── secrets/*.yaml                encrypted: API keys, Tailscale auth key
├── .github/
│   ├── CODEOWNERS                paths that need your review
│   └── workflows/check.yml       nix flake check on each pull request
├── hosts/cuttlefish/
│   ├── default.nix               boot, nvidia, users, firewall, nix-ld, comin
│   ├── hardware.nix              from nixos-generate-config
│   ├── disk.nix                  disko layout
│   └── services.nix              tailscaled, ollama, openclaw
├── modules/app.nix               the app module and its fixed sandbox
├── apps/                         one data file per app
│   └── ports.nix                 port registry, checked for conflicts
├── home/peter.nix                tools, shell, git, gh, direnv
├── templates/                    project templates for nix flake init -t
└── CLAUDE.md                     rules and commands for Claude
```

### Layers

| Layer | Contains | Location |
| --- | --- | --- |
| 1. Machine | Hardware, kernel, driver, boot, disks, users, firewall, Nix settings, services, apps | `hosts/`, `modules/`, `apps/` |
| 2. User environment | Tools and their settings for `peter` | `home/` |
| 3. State and secrets | Tokens, node keys, models, app data, encrypted secrets. Created at runtime, never rebuilt | `~`, `/var/lib`, `secrets/` |

### Tool placement

A tool has three parts: the binary, the settings and the state. Each part can be in a different layer. Most tools are fully in layer 2.

| Tool | Binary | Settings | State (layer 3) |
| --- | --- | --- | --- |
| Tailscale | 1: `services.tailscale` installs the daemon and the CLI at the same version | 1: daemon settings (`--operator=peter`, `--ssh`, tags, auth key file) | Node key in `/var/lib/tailscale`. Auth key in sops |
| gh | 2: `programs.gh` | 2: `programs.gh.settings` | Token in `~/.config/gh/hosts.yml`, from one login |
| git | 2 | 2: `programs.git` | None |
| Claude Code | 2: native installer, with automatic updates | 2: `settings.json` and `CLAUDE.md`, managed by home-manager | `~/.claude/.credentials.json` |
| Nix | 1 | 1: binary caches (CUDA included), `trusted-users`, flakes | None |
| Ollama CLI | 1: included with the Ollama service | 1: host, port, model list, keep-alive | `/var/lib/ollama` |
| NVIDIA tools | 1: included with the driver | 1 | None |
| node, python, uv | The flake of each project. One default version in 2 for scripts | The configuration of each project | The project directory |
| vim, curl, htop | 1: a minimum recovery set for root. 2: the full set | 2: dotfiles | None |

### Placement rules

1. It needs root, a network device, the kernel, or more access than the app sandbox gives: it is a service in `hosts/`.
2. A service or app needs a program: add the program to the `path` of that unit, not to the machine-wide package list.
3. It is a long-running process that runs in the app sandbox: it is an app in `apps/`.
4. You or Claude use it interactively: it is a tool in `home/`.
5. It is a token, a key or data: it is in layer 3. Do not put it in Nix. Use sops if you can set it before boot. If not, log in one time.

### Change approval

| Paths | Contains | Merge |
| --- | --- | --- |
| `apps/` | App declarations | Automatic after checks |
| `home/` | Tools and dotfiles for `peter` | Automatic after checks |
| `templates/` | Project templates | Automatic after checks |
| `hosts/`, `modules/`, `flake.nix`, `flake.lock`, `.sops.yaml`, `secrets/`, `.github/`, `CLAUDE.md` | Machine, services, app sandbox, versions, secrets, approval rules, Claude rules | Your review |

Enforcement: branch protection with code-owner review; `CODEOWNERS` on reviewed paths; the app module reads `apps/*.nix` as data, not as NixOS modules, and has no option for root or extra capabilities; Claude's GitHub token has no administration rights; comin deploys `main` only.

## Services and apps

| Name | Type | Runs as | Tailnet address |
| --- | --- | --- | --- |
| Ollama | Service: `services.ollama`, CUDA build | `ollama`. Models in `/var/lib/ollama` | `https://cuttlefish.<tailnet>.ts.net:11434` |
| OpenClaw | Service: custom unit with sandboxing | `openclaw`. `ProtectHome=yes`. Workspace in `/var/lib/openclaw` | One port or hostname |
| Harnesses | App: `app-<name>` | Dynamic user. API keys as credentials | One port for each harness |
| Node apps | App: `app-<name>` | Dynamic user | One port for each app |
| Static sites | App: `app-<name>`, `static-web-server` | Dynamic user | One port for each site |

OpenClaw is a service, not an app, because it is an agent with shell access and nixpkgs marks it as insecure. As user `openclaw`, it can reach Ollama on `127.0.0.1` and its workspace, but not `~/.claude`, `~/.config/gh` or the secrets of `peter`.

### App module

Each app is one data file, `apps/<name>.nix`. The module makes a system unit `app-<name>` with `DynamicUser=yes`, `StateDirectory=app-<name>`, `ProtectHome=yes`, `ProtectSystem=strict`, `PrivateTmp=yes`, `NoNewPrivileges=yes`, secrets through `LoadCredential`, restart on failure, a bind to `127.0.0.1:<port>` and a tailnet entry.

```nix
# apps/example-node.nix
{ pkgs }: {
  port    = 8101;                          # checked against apps/ports.nix
  package = pkgs.callPackage ./example-node { };
  cmd     = "node server.mjs";
  env     = { LOG_LEVEL = "info"; };
  secrets = [ "openrouter-key" ];          # sops secret, given as a credential
  tailnet = true;                          # default
}
```

### Tailnet exposure

Default: `tailscale serve --bg --https=<port> http://127.0.0.1:<port>` per app, giving `https://cuttlefish.<tailnet>.ts.net:<port>` with a valid TLS certificate. Option: [tsnsrv](https://github.com/boinkor-net/tsnsrv), one tailnet node per app with its own name and per-app ACLs. Firewall: `networking.firewall.trustedInterfaces = [ "tailscale0" ]`, no other port open.

## Auth and secrets

Each credential is set up one time per machine. Rebuilds, upgrades, rollbacks and reboots do not change login state.

| Type | Examples | Location | In git |
| --- | --- | --- | --- |
| Interactive login | Claude Code (OAuth), GitHub token | `~/.claude`, `~/.config/gh` | No. Included in the `/home` backup |
| Secret for a service or app | Harness API keys, Tailscale auth key | `secrets/*.yaml`, sops-encrypted, decrypted to `/run` at boot | Yes, encrypted |
| Machine identity | SSH host key, Tailscale node key | `/etc/ssh`, `/var/lib/tailscale` | No. Created at first boot |

| Credential | Setup | Lifetime | Action needed |
| --- | --- | --- | --- |
| Claude Code | `claude`, then `/login`, one time per machine | Refreshes automatically | Log in again only after a revoke or a long period with no use |
| GitHub on cuttlefish | Fine-grained token: contents and pull requests write, no administration | Until the expiry that you set | Make a new token at expiry |
| Tailscale node | Auth key from sops, through `services.tailscale.authKeyFile` | No expiry for a tagged node | None |
| App API keys | Added with `sops secrets/apps.yaml` | Until the provider rotates the key | Edit and open a pull request |
| sops | The host SSH key converts to an age key | Life of the installation | One time per new machine |

New machine: install NixOS from the flake; `ssh-to-age < /etc/ssh/ssh_host_ed25519_key.pub`; add the result to `.sops.yaml` and run `sops updatekeys`; rebuild; log in to `claude` and `gh` once.

## Claude operations

1. Create a branch in `~/config`. Edit the files.
2. Run `nix flake check` and `nixos-rebuild build`.
3. Run `nvd diff /run/current-system ./result`.
4. Commit, push and open a pull request.
5. Auto-merge for `apps/`, `home/` or `templates/`; otherwise ask for review.
6. Wait for the comin deploy; verify with `systemctl status` and `curl`.
7. If it fails, open a revert pull request.

| Task | Command | Access setting |
| --- | --- | --- |
| Read logs | `journalctl -u <unit>` | `peter` in `systemd-journal` |
| Read status | `systemctl status`, `systemctl cat`, `systemd-analyze security` | None |
| Read evaluated configuration | `nix eval .#nixosConfigurations.cuttlefish.config.<option>` | None |
| Restart | `systemctl restart app-<name>` | polkit rule for `app-*`, `ollama`, `openclaw` only |
| Test in a VM | `nixos-rebuild build-vm`, `nixosTest` | `peter` in `kvm` |

Upgrades are `flake.lock` pull requests with the `nvd diff` in the description. Claude Code uses its native installer and updates itself. A user unit runs `claude remote-control` with `Restart=always`; linger is on for `peter`.

## Development

Each project has its own `flake.nix` and toolchain (`nix flake init -t ~/config#node`, nix-direnv). Temporary dev servers run under `systemd-run --user` bound to `127.0.0.1`, published with `tailscale serve`; a dev server worth keeping becomes an app. GPU projects use `cudaPackages` or `uv` with `nix-ld`. 8 GB of VRAM cannot hold Ollama models and a large job at once: stop Ollama or shorten `OLLAMA_KEEP_ALIVE` before large jobs.

## Constraints

| Constraint | Control |
| --- | --- |
| CUDA packages are unfree and not in the default binary cache | Add the CUDA binary cache to `nix.settings` |
| Prebuilt Linux binaries and pip wheels do not run without changes | `programs.nix-ld`; `buildFHSEnv` for one difficult tool |
| nixpkgs marks OpenClaw as insecure | Pin it in `permittedInsecurePackages`; run it sandboxed |
| One GPU with 8 GB of VRAM | Short `OLLAMA_KEEP_ALIVE`; stop Ollama during large jobs |

## Open decisions (at the time)

- Tailnet name for each app: `tailscale serve` ports, tsnsrv, or Tailscale Services.
- Where the check workflow runs: GitHub-hosted runners, or a runner that can build the full system.
- Other machines (octopus, squid): add each one as `hosts/<name>`, or not.
