# System config for my nixos laptop
{
  nixos-hardware,
  pkgs,
  vals,
  lib,
  ...
}: rec {
  imports = [
    ./hardware-configuration.nix
    nixos-hardware.nixosModules.framework-13-7040-amd
  ];

  hardware.enableRedistributableFirmware = true;
  hardware.firmware = with pkgs; [
    linux-firmware
  ];

  settings = {
    username = vals.username;
    fullName = vals.fullName;
    email = vals.email;
  };

  home-manager.users.${vals.username} = {
    settings = settings;
    modules = {
      common.enable = true;
      hyprland.enable = true;
      display.enable = true;

      apps = {
        ghostty.enable = true;
        cider.enable = true;
      };
    };

    catppuccin = {
      flavor = "mocha";
      enable = true;
      autoEnable = true;
    };

    home.stateVersion = vals.stateVersion;
  };

  nixos = {
    discord.enable = true;
    common.enable = true;
    kernel.enable = true;
    display.enable = true;
    tailscale = {
      enable = true;
      tailnetDomain = "azules-stargazer.ts.net";
    };
    moonlight.enable = true;
    steam.enable = true;
  };

  catppuccin = {
    flavor = "mocha";
    enable = true;
    autoEnable = true;
    cache.enable = true;
  };

  boot = {
    loader.systemd-boot.enable = true;
    loader.efi.canTouchEfiVariables = true;
  };

  services.bootvine.enable = true;

  users.mutableUsers = true;

  # iwctl station wlan0 connect "wifi-name"
  networking.wireless.iwd = {
    enable = true;
    settings.DriverQuirks.PowerSaveDisable = "*";
  };

  nixpkgs.hostPlatform = "x86_64-linux";

  security.polkit.enable = true;

  # nixos-hardware sets tlp.enable to the negation of
  # power-profiles-daemon.enable, resolved at build time. That value does
  # not reliably match power-profiles-daemon.enable's own build-time
  # value on this host. Do not trust it. Force tlp off here instead.
  services.tlp.enable = lib.mkForce false;

  hardware.cpu.amd.updateMicrocode = true;
  hardware.graphics = {
    enable = true;
  };

  fonts = {
    packages = with pkgs; [
      sfmono
    ];
  };

  system.stateVersion = vals.stateVersion;

  # i don't know, some home-manager thing
  environment.pathsToLink = [
    "/share/applications"
    "/share/xdg-desktop-portal"
  ];
}
