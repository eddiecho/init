{pkgs, ...}: let
  # Claude Code runs this script for the "command" plugin source, at install
  # and at each startup. The script must print exactly one line on stdout:
  # the path of the generated plugin directory.
  # nvim comes from PATH, so the script uses the user's Neovim, Mason and
  # the language servers on the user's PATH.
  # Neovim and the user config can write to stdout. Send that to stderr.
  generate = pkgs.writeShellScript "claude-mason-lsp" ''
    set -eu
    out="''${XDG_CACHE_HOME:-$HOME/.cache}/claude-mason-lsp"
    mkdir -p "$out/.claude-plugin"
    MASON_LSP_PLUGIN_JSON="$out/.claude-plugin/plugin.json" \
      nvim --headless -c "luafile ${./generate.lua}" -c "qa!" >&2
    echo "$out"
  '';
in {
  modules.apps.claude.plugins.mason-lsp = {
    description = "Language servers that Neovim enables";
    source = {
      source = "command";
      command = "${generate}";
    };
  };
}
