-- ~/.config/nvim links to <repo>/static/nvim. Go up two levels to find the system flake.
local config_dir = vim.uv.fs_realpath(vim.fn.stdpath("config"))
local repo = config_dir and vim.fs.dirname(vim.fs.dirname(config_dir))
local host = os.getenv("NIXOS_FLAKE_NAME")

if not (repo and host and vim.uv.fs_stat(repo .. "/flake.nix")) then
	return {}
end

local outputs = vim.fn.has("mac") == 1 and "darwinConfigurations" or "nixosConfigurations"

-- builtins.getFlake copies the repo into the store, and go-to-definition then opens that read-only copy.
-- flake-compat with an outPath src evaluates the checkout in place.
local self = string.format(
	[[(let
  lock = builtins.fromJSON (builtins.readFile %s/flake.lock);
  compat = lock.nodes.${lock.nodes.root.inputs.flake-compat}.locked;
  flake-compat = import (builtins.fetchTarball {
    url = "https://github.com/${compat.owner}/${compat.repo}/archive/${compat.rev}.tar.gz";
    sha256 = compat.narHash;
  });
in (flake-compat { src = { outPath = %s; }; }).outputs)]],
	repo,
	repo
)
local system = string.format("%s.%s.%s", self, outputs, host)

-- nixd resolves every "lib.<name>" through the nixpkgs expression's "lib" attribute.
-- Use the lib of this repo, so "lib.<name>" also finds the functions in lib/default.nix.
local nixpkgs =
	string.format("(%s.pkgs // { lib = import %s/lib (%s.inputs // { self = %s; }); })", system, repo, self, self)

return {
	settings = {
		nixd = {
			nixpkgs = { expr = nixpkgs },
			options = {
				-- The name "nixos" replaces nixd's default set. The default evaluates <nixpkgs> and duplicates every nixpkgs option.
				nixos = { expr = system .. ".options" },
				["home-manager"] = { expr = system .. ".options.home-manager.users.type.getSubOptions []" },
			},
		},
	},
}
