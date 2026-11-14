{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.nixos.lutris;
in {
  options.nixos.lutris = {
    enable = lib.mkEnableOption "Enable lutris";
  };

  config = lib.mkIf (cfg.enable && config.nixos.display.enable) {
    environment.systemPackages = [pkgs.lutris];
    # Wine runs 32-bit Windows code, so it needs the 32-bit graphics drivers.
    hardware.graphics.enable32Bit = true;
  };
}
