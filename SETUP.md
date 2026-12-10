# Setup

One-time steps for the cuttlefish configuration. The design is in the
"Cuttlefish configuration management" doc.

## 1. GitHub

1. Create a free GitHub organization (the website only; the API cannot create one).
   Merge queues need an organization-owned repository.
2. Create a public repository in it, and push this repo to `main`.
3. Run `scripts/github-setup.sh cephalo-net/nix-config`. It sets the merge options, the
   fork approval policy, the `cuttlefish` environment and the ruleset on `main`
   (pull requests only, required checks `check` and `trial`, merge queue with one
   entry at a time).
4. In Settings > General > Features, set issue creation to collaborators only.
   (The script already limits pull request creation to collaborators.)
5. Give Claude a fine-grained token for this repository: contents and pull
   requests read and write, no administration.

## 2. Tailscale

Done through the Tailscale API on 2026-12-10:

- The tailnet policy has `tag:server` and `tag:ci`; CI (`tag:ci`) reaches only port 22 on
  `tag:server`; SSH rules: `tag:ci` → `deploy` (accept), your devices → `peter` (accept)
  and `root` (check). The policy's `tests` and `sshTests` check this on every save.
- A federated identity for GitHub Actions: scope `auth_keys`, tag `tag:ci`, issuer
  `https://token.actions.githubusercontent.com`, subject
  `repo:cephalo-net@366714953/nix-config@1489063321:environment:cuttlefish`.
  This repository uses GitHub's immutable subject format (owner and repo IDs), so the
  `repo:cephalo-net/nix-config:...` form would not match.
- Its client ID and audience are in the `TS_CLIENT_ID` and `TS_AUDIENCE` variables of the
  `cuttlefish` environment. Neither is secret.
- A one-time, pre-approved auth key tagged `tag:server`, for the install (expires 2026-12-17).

## 3. Firmware (at the machine)

Press Del at boot, then F7 for Advanced Mode.

1. Tool > ASUS EZ Flash 2: update from 0812 to the latest version (1701) from a FAT32 USB stick.
2. Advanced > CPU Configuration > Intel Virtualization Technology: Enabled.
3. Advanced > SATA Configuration > SATA Mode: AHCI (it is IDE today).
4. At install time only: Boot > CSM > Launch CSM: Disabled, so the installer boots in UEFI mode.

## 4. Before the reinstall

Back up to another machine on the tailnet:

- `~/Projects`, `~/pitch_sim`, `~/EveryMind`, `~/ml`, `~/duo-stock-watch`
- `~/openclaw-local/state`
- `~/.claude`, `~/.claude.json` (logins and folder trust), `~/.config/gh`, `~/.ssh`
- Optional: `~/.ollama/models` (11 GB; can be downloaded again)

## 5. Install

1. Boot the NixOS 26.11 installer USB. In the F8 boot menu, select the entry that starts with "UEFI:".
2. Partition and install (this erases the disk):

   ```sh
   sudo nix --extra-experimental-features 'nix-command flakes' run github:nix-community/disko -- \
     --mode destroy,format,mount --flake github:cephalo-net/nix-config#cuttlefish
   sudo nixos-install --no-root-passwd --flake github:cephalo-net/nix-config#cuttlefish \
     --option extra-substituters https://cache.nixos-cuda.org \
     --option extra-trusted-public-keys cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M=
   ```

3. Set the console root password (stored on the machine, not in git):

   ```sh
   sudo mkdir -p /mnt/var/lib/secrets
   mkpasswd | sudo install -m 600 /dev/stdin /mnt/var/lib/secrets/root-password-hash
   ```

4. Write the one-time Tailscale auth key, so cuttlefish joins the tailnet on first boot
   by itself (paste the key when asked):

   ```sh
   read -rsp 'auth key: ' k; echo "$k" | sudo install -m 600 /dev/stdin /mnt/var/lib/secrets/tailscale-authkey
   ```

   Reboot. cuttlefish joins as `tag:server`; no console login is needed.

5. Turn on deploys: `gh variable set DEPLOY_ENABLED --repo cephalo-net/nix-config --body true`.
   Until then, the trial and deploy jobs are skipped.
6. Run the `health` workflow by hand. Then restore the backups, including `~/.claude`
   and `~/.claude.json`.
7. Remote control: the `claude-remote-control` user service starts at boot in `~/Projects`.
   If the Claude login was not restored, log in once: `cd ~/Projects && claude`, then `/login`,
   then `systemctl --user restart claude-remote-control`.

## 6. First tests on the real machine

- Open a small pull request (for example, a comment change). It goes through the queue and the trial.
- Open a pull request that changes the kernel (for example, `boot.kernelPackages`). It tests the one-time boot.
- Check that `bootctl set-oneshot` works on this firmware before the first real kernel change.
