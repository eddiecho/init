{
  config,
  pkgs,
  lib,
  ...
}: let
  inherit (config.settings) username;
  cfg = config.darwin.common;
in {
  options.darwin.common.enable = lib.mkEnableOption "Enable common";

  config = lib.mkIf cfg.enable {
    environment.systemPackages = with pkgs; [
      cloc
      curl
      fd
      nix-output-monitor
      file
      home-manager
      htop
      jq
      pkg-config
      ripgrep
      tldr
      tree
      unzip
      wormhole-william
    ];

    # Rex is not in nixpkgs.
    homebrew = {
      enable = true;
      user = username;
      casks = ["rex-app"];
      # /Applications is root-owned on this machine. Homebrew would call sudo,
      # and activation has no TTY to read a password.
      caskArgs.appdir = "/Users/${username}/Applications";
    };

    # The activation script runs as root, so it can write to /Applications.
    # Copy only when Rex.app is missing or older, so a Rex self-update is not
    # reverted.
    system.activationScripts.postActivation.text = ''
      rexSrc="/Users/${username}/Applications/Rex.app"
      rexDst="/Applications/Rex.app"
      if [ -d "$rexSrc" ]; then
        rexSrcVer=$(/usr/bin/defaults read "$rexSrc/Contents/Info" CFBundleVersion)
        rexDstVer=$(/usr/bin/defaults read "$rexDst/Contents/Info" CFBundleVersion 2>/dev/null || echo 0)
        if [ "$rexSrcVer" -gt "$rexDstVer" ]; then
          echo "copying Rex.app to /Applications..." >&2
          rm -rf "$rexDst"
          /usr/bin/ditto "$rexSrc" "$rexDst"
        fi
      fi
    '';

    users.users.${username} = {
      name = username;
      home = "/Users/${username}";
    };

    nix = {
      extraOptions = ''
        experimental-features = nix-command flakes
        warn-dirty = false
      '';

      gc = {
        # Automatic GC intentionally disabled on Darwin — Determinate's Nix
        # daemon (see hosts/aarch64-darwin) owns its own GC schedule, and
        # nix-darwin's timer fights it. Use `nix-collect-garbage -d` or
        # `just gc` to GC manually.
        # automatic = true;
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

        auto-optimise-store = lib.mkIf (!pkgs.stdenv.hostPlatform.isDarwin) true;
      };
    };
  };
}
