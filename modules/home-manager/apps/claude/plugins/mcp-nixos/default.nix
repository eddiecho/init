{
  pkgs,
  lib,
  ...
}: let
  name = "mcp-nixos";
  description = "MCP server for NixOS, Home Manager, and nix-darwin options and packages";
in {
  modules.apps.claude.plugins.${name} = {
    inherit description;
    source = pkgs.symlinkJoin {
      name = "claude-plugin-${name}";
      paths = [
        (pkgs.writeTextDir ".claude-plugin/plugin.json" (builtins.toJSON {inherit name description;}))
        (pkgs.writeTextDir ".mcp.json" (builtins.toJSON {
          mcpServers.nixos.command = lib.getExe pkgs.mcp-nixos;
        }))
      ];
    };
  };
}
