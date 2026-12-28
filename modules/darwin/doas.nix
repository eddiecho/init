{
  config,
  pkgs,
  lib,
  ...
}: let
  inherit (config.settings) username;
  cfg = config.darwin.doas;

  src = pkgs.fetchFromGitHub {
    owner = "slicer69";
    repo = "doas";
    rev = "6.3p12";
    hash = "sha256-mkDnD33H/9timTmZG+9oENukmJANtfsnb+SZynDoy7w=";
  };

  sdk = "/Library/Developer/CommandLineTools/SDKs/MacOSX.sdk";

  doasConf = pkgs.writeText "doas.conf" ''
    permit keepenv ${username}
  '';

  doasPam = pkgs.writeText "doas-pam" ''
    auth       required       pam_opendirectory.so
    account    required       pam_permit.so
    password   required       pam_deny.so
    session    required       pam_permit.so
  '';
in {
  options.darwin.doas.enable = lib.mkEnableOption "Enable doas";

  config = lib.mkIf cfg.enable {
    # The Nix Apple SDK has no PAM headers and no libpam stub. The Command
    # Line Tools SDK has both, so the activation script compiles with the
    # system clang. The Nix store cannot hold a setuid file, so the script
    # installs the binary to /usr/local/bin.
    system.activationScripts.postActivation.text = ''
      echo "installing doas..." >&2
      if [ ! -d ${sdk} ]; then
        echo "doas: ${sdk} not found. Run xcode-select --install." >&2
        exit 1
      fi
      doasBuild=$(mktemp -d)
      cp -R ${src}/. "$doasBuild"
      chmod -R u+w "$doasBuild"
      env -i PATH=/usr/bin:/bin:${pkgs.byacc}/bin HOME="$doasBuild" SDKROOT=${sdk} \
        make -C "$doasBuild" CC=/usr/bin/clang YACC=byacc SYSCONFDIR=/etc doas
      mkdir -p /usr/local/bin
      install -o root -g wheel -m 4755 "$doasBuild/doas" /usr/local/bin/doas
      rm -rf "$doasBuild"

      install -o root -g wheel -m 0644 ${doasConf} /etc/doas.conf
      install -o root -g wheel -m 0644 ${doasPam} /etc/pam.d/doas
    '';
  };
}
