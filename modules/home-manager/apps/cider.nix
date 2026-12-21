{
  config,
  pkgs,
  lib,
  ...
}: let
  cfg = config.modules.apps.cider;
in {
  options.modules.apps.cider = {
    enable = lib.mkEnableOption "Enable cider";
  };

  config = lib.mkIf cfg.enable {
    home.packages = [pkgs.cider-2];
  };
}
