{
  config,
  pkgs,
  lib,
  ...
}: let
  inherit (config.settings) username;
  cfg = config.nixos.common;
in {
  options.nixos.common.enable = lib.mkEnableOption "Enable common";

  config = lib.mkIf cfg.enable {
    users.mutableUsers = lib.mkDefault false;

    users.users.${username} = {
      shell = pkgs.zsh;
      isNormalUser = lib.mkDefault true;
      extraGroups = ["networkmanager" "wheel"];
    };

    time.timeZone = "America/Los_Angeles";

    security.sudo.enable = false;
    security.doas = {
      enable = true;
      extraRules = [
        {
          groups = ["wheel"];
          persist = true;
          keepEnv = true;
        }
      ];
    };

    environment.systemPackages = with pkgs; [
      (runCommand "sudo-doas-symlink" {} ''
        mkdir -p $out/bin
        ln -s ${config.security.wrapperDir}/doas $out/bin/sudo
      '')
      awscli2
      cloc
      curl
      fastfetch
      fd
      file
      home-manager
      htop
      hwinfo
      jq
      nix-output-monitor
      pkg-config
      ripgrep
      tldr
      tree
      unzip
      wormhole-william
    ];

    programs = {
      zsh.enable = true;

      # nix-ld lets unpatched dynamic binaries (e.g. tools downloaded by
      # Mason, language servers shipped as glibc ELFs) find their libs.
      # openssl is here because several such binaries link against it.
      nix-ld = {
        enable = true;
        libraries = with pkgs; [
          openssl
        ];
      };
    };

    nix = {
      extraOptions = ''
        experimental-features = nix-command flakes
        warn-dirty = false
      '';

      gc = {
        automatic = true;
        options = "--delete-older-than 7d";
      };

      settings = {
        trusted-users = [
          "root"
          "@wheel"
          username
        ];

        allowed-users = [
          "@wheel"
          username
        ];

        auto-optimise-store = true;
      };
    };
  };
}
