# System config for my work macbooks
{vals, ...}: rec {
  settings = {
    username = vals.darwinUsername;
    fullName = vals.fullName;
    email = vals.workEmail;
  };

  # Determinate's Nix installer manages the Nix daemon out-of-band, so let
  # nix-darwin keep its hands off it.
  nix.enable = false;

  darwin = {
    common.enable = true;
    doas.enable = true;
  };

  home-manager.users.${settings.username} = {
    settings = settings;
    modules = {
      common.enable = true;
      display.enable = false;
      hyprland.enable = false;
    };

    catppuccin = {
      enable = true;
      autoEnable = false;
    };

    # Append, not prepend, so Nix tools take priority over Homebrew tools.
    programs.zsh.initContent = ''
      path+=(/opt/homebrew/bin /opt/homebrew/sbin)
    '';

    home.stateVersion = vals.stateVersion;
  };

  system.stateVersion = 6;
}
