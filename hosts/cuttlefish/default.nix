{ ... }:
{
  imports = [
    ./hardware.nix
    ./disk.nix
    ./boot.nix
    ../../modules
  ];

  networking.hostName = "cuttlefish";
  system.stateVersion = "26.11";
}
