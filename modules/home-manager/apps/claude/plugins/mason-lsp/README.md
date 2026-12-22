# mason-lsp

Claude Code plugin that registers every language server the Neovim config
enables. A server can come from Mason or from PATH (for example nixd, which
home-manager installs).

The marketplace entry uses the `command` plugin source. Claude Code runs the
`generate` script from `default.nix` at install and again at each startup.
The script starts
headless Neovim with the user config, and `generate.lua` writes
`plugin.json` from three sources:

- `vim.lsp.is_enabled`, for the servers the config enables
- `vim.lsp.config`, for each server's command, filetypes, `settings` and
  `init_options`
- `vim.filetype`, for the file extensions of those filetypes

A server whose executable is not on PATH is left out.

Extension detection uses the file name only. An extension that Neovim
resolves from file contents (for example `.tf`) maps to its name-only
result. Add an override in `static/nvim/lua/filetypes.lua` to change it.
