{ config, pkgs, ... }:
{
  services.ollama = {
    enable = true;
    host = "127.0.0.1";
    package = if config.cuttlefish.gpu.enable then pkgs.ollama-cuda else pkgs.ollama;
  };
}
