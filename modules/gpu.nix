# RTX 3070 (Ampere). The VM test turns this off.
{ config, lib, ... }:
{
  options.cuttlefish.gpu.enable = lib.mkOption {
    type = lib.types.bool;
    default = true;
    description = "Use the NVIDIA GPU and the CUDA build of Ollama.";
  };

  config = lib.mkIf config.cuttlefish.gpu.enable {
    services.xserver.videoDrivers = [ "nvidia" ];
    hardware.graphics.enable = true;
    hardware.nvidia = {
      open = true;
      modesetting.enable = true;
      nvidiaPersistenced = true;
      package = config.boot.kernelPackages.nvidiaPackages.stable;
    };
  };
}
