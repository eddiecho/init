vim.pack.add({
	"https://github.com/mason-org/mason.nvim",
	"https://github.com/mason-org/mason-lspconfig.nvim",
})

local utils = require("utils")
require("mason").setup()

local ensure_installed = {
	"lua_ls",
	"superhtml",
	"tofu_ls",
	"zls",
}

if vim.fn.executable("go") == 1 then
	ensure_installed[#ensure_installed + 1] = "gopls"
end

if utils.is_unix_like() then
	ensure_installed[#ensure_installed + 1] = "bashls"
end

if utils.is_neovide() then
	ensure_installed[#ensure_installed + 1] = "roslyn_ls"
end

require("mason-lspconfig").setup({
	ensure_installed = ensure_installed,
	automatic_enable = true,
})

for _, svr in ipairs(ensure_installed) do
	vim.lsp.enable(svr)
end

-- Mason does not install these servers. Home-manager or a project dev shell puts them on PATH.
-- Neovim must start with that PATH, because the check runs once at startup.
local path_servers = {
	clangd = "clangd",
	nixd = "nixd",
	pyright = "pyright-langserver",
	ts_ls = "typescript-language-server",
}
for name, executable in pairs(path_servers) do
	if vim.fn.executable(executable) == 1 then
		vim.lsp.enable(name)
	end
end
