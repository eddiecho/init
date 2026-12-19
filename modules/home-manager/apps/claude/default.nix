{
  config,
  pkgs,
  lib,
  ...
}: let
  cfg = config.modules.apps.claude;
in {
  options.modules.apps.claude = {
    enable = lib.mkEnableOption "Enable Claude Code";
  };

  # Entries under static/claude/ (CLAUDE.md, commands, ...) are
  # symlinked individually into ~/.claude/
  config = lib.mkIf cfg.enable {
    home.packages = with pkgs; [claude-code mcp-nixos];

    # ~/.claude/skills must be a real directory, not a symlink into the
    # checkout. Claude Code writes synced claude.ai skills into it.
    home.file =
      lib.mapAttrs' (
        name: src: lib.nameValuePair ".claude/skills/${name}" {source = src;}
      )
      pkgs.claude-skills;
  };
}
