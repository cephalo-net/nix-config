# Everything except hardware, disk and boot. The VM lockout test imports this.
{ ... }:
{
  imports = [
    ./base.nix
    ./access.nix
    ./gpu.nix
    ./ollama.nix
    ./user.nix
  ];
}
