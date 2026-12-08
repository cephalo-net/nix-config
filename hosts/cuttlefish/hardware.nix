# Generated with `nixos-generate-config --show-hardware-config --no-filesystems`
# on the Arch install (ASUS P8B75-M, i7-3770). File systems come from disk.nix.
{
  config,
  lib,
  modulesPath,
  ...
}:
{
  imports = [ (modulesPath + "/installer/scan/not-detected.nix") ];

  # ata_piix: the SATA controller is in IDE mode today. ahci: for after it is
  # switched to AHCI in the firmware settings. Both are listed so either works.
  boot.initrd.availableKernelModules = [
    "xhci_pci"
    "ehci_pci"
    "ata_piix"
    "ahci"
    "sd_mod"
    "usb_storage"
    "usbhid"
  ];
  boot.kernelModules = [ "kvm-intel" ];

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
  hardware.cpu.intel.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
  hardware.enableRedistributableFirmware = true;
}
