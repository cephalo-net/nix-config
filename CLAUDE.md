# cuttlefish config

NixOS configuration for cuttlefish. GitHub Actions deploys it with deploy-rs.

## Rules

- Change the machine only through pull requests to this repository. Do not run
  `nixos-rebuild switch` or `test` on cuttlefish; local users have no sudo.
- Open pull requests with `scripts/open-pr.sh` (it turns on auto-merge). A pull
  request joins the merge queue when `check` passes.
  The `trial` job then applies it to cuttlefish and runs the health check.
- Format with `nix fmt -- $(git ls-files "*.nix")`. Before a push, run `nix flake check --no-build` and
  `nix eval --raw .#nixosConfigurations.cuttlefish.config.system.build.toplevel.drvPath`.
- Never put a secret in a `.nix` file. This repository is public.
- Services bind to 127.0.0.1. The firewall trusts only `tailscale0`.

## Layout

- `hosts/cuttlefish/`: hardware, disk (disko), boot (systemd-boot, panic=10, watchdog)
- `modules/`: base, access (users, sudo, Tailscale SSH), gpu, ollama
- `scripts/apply.sh`: switch, or one-time boot when initrd/kernel/kernel-modules change
- `scripts/health.sh`: health check over the tailnet
- `tests/lockout.nix`: VM test run by `check`
- `.github/workflows/`: ci (check, trial), deploy, health
- `scripts/open-pr.sh`: open a pull request with auto-merge on

## Logs and status on cuttlefish

- `journalctl -u <unit>` (peter is in systemd-journal)
- `nixos-version --configuration-revision` shows the deployed commit
