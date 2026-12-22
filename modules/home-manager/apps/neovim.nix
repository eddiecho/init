{
  config,
  pkgs,
  lib,
  ...
}: let
  cfg = config.modules.apps.neovim;
in {
  options.modules.apps.neovim = {
    enable = lib.mkEnableOption "Enable neovim";
    package = lib.mkPackageOption pkgs "neovim" {};
  };

  config = lib.mkIf cfg.enable {
    programs.neovim = {
      enable = true;
      defaultEditor = true;
      viAlias = true;
      vimAlias = true;
      vimdiffAlias = true;

      withRuby = false;
      withPython3 = false;

      # Keep HM from writing ~/.config/nvim/init.lua
      # mkOutOfStoreSymlink routes through /nix/store/ which is read-only
      # and blocks nvim's plugin lockfile writes
      sideloadInitLua = true;
    };

    # static/nvim installs and configures catppuccin with vim.pack.
    # The catppuccin port adds a second copy and calls setup() again.
    catppuccin.nvim.enable = false;

    home.packages = with pkgs; [
      tree-sitter
      nixd
    ];

    programs.git.settings.core.editor = lib.mkForce "${lib.getExe cfg.package}";

    home.sessionVariables = {
      EDITOR = lib.mkDefault "${lib.getExe cfg.package}";
      MANPAGER = lib.mkDefault "${lib.getExe cfg.package} +Man!";
    };
  };
}
