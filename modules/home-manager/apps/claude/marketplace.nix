{
  config,
  pkgs,
  lib,
  vals,
  ...
}: let
  cfg = config.modules.apps.claude;

  marketplaceJson = {
    name = cfg.marketplaceName;
    description = "Claude Code plugins for this system configuration";
    owner.name = vals.fullName;
    plugins =
      lib.mapAttrsToList (name: plugin: {
        inherit name;
        inherit (plugin) description;
        source =
          if lib.isDerivation plugin.source
          then "./plugins/${name}"
          else plugin.source;
      })
      cfg.plugins;
  };

  # Claude Code copies plugin directories into its cache. Use real files, not
  # symlinks into the store.
  marketplace = pkgs.runCommand "claude-${cfg.marketplaceName}-marketplace" {} ''
    mkdir -p $out/.claude-plugin $out/plugins
    cp ${pkgs.writeText "marketplace.json" (builtins.toJSON marketplaceJson)} \
      $out/.claude-plugin/marketplace.json
    ${lib.concatStrings (lib.mapAttrsToList (name: plugin:
        lib.optionalString (lib.isDerivation plugin.source) ''
          cp -rL ${plugin.source} $out/plugins/${name}
        '')
      cfg.plugins)}
  '';

  marketplacePath = "${config.home.homeDirectory}/.claude/${cfg.marketplaceName}-marketplace";
in {
  options.modules.apps.claude = {
    marketplaceName = lib.mkOption {
      type = lib.types.str;
      default = vals.claudeMarketplaceName;
      description = ''
        Name this system's local plugin marketplace is registered under.
        The marketplace is linked to ~/.claude/<marketplaceName>-marketplace.
      '';
    };

    plugins = lib.mkOption {
      type = lib.types.attrsOf (lib.types.submodule {
        options = {
          description = lib.mkOption {type = lib.types.str;};
          source = lib.mkOption {
            type = lib.types.either lib.types.package (lib.types.attrsOf lib.types.str);
            description = ''
              A plugin directory, copied to plugins/<name> in the marketplace,
              or a Claude Code plugin source object, used as is.
            '';
          };
        };
      });
      default = {};
      description = "Plugins in this system's local marketplace. Each one is installed and updated at activation.";
    };
  };

  config = lib.mkIf cfg.enable {
    # The registered path stays the same when the marketplace changes.
    # `force` replaces the symlink into the checkout that `just claude` made before.
    home.file.".claude/${cfg.marketplaceName}-marketplace" = {
      source = marketplace;
      force = true;
    };

    # Claude Code writes to settings.json itself, so merge the key instead of
    # managing the file.
    #
    # The marketplace update and plugin install/update run in this same
    # activation step, right after the registration, rather than as a
    # separate command: nixos-rebuild switch blocks on this activation
    # finishing, so anything that depends on the marketplace being registered
    # has to happen inside it to avoid racing a separate out-of-band step.
    # This step must run after linkGeneration, which creates the marketplace link.
    home.activation.claudeMarketplace = lib.hm.dag.entryAfter ["linkGeneration"] ''
      settings="${config.home.homeDirectory}/.claude/settings.json"
      run mkdir -p "$(dirname "$settings")"
      [ -e "$settings" ] || run sh -c 'echo "{}" > "$1"' _ "$settings"
      tmp=$(mktemp)
      ${pkgs.jq}/bin/jq \
        --arg name "${cfg.marketplaceName}" \
        --arg path "${marketplacePath}" \
        '.extraKnownMarketplaces[$name] = {source: {source: "directory", path: $path}}' \
        "$settings" > "$tmp"
      run cp "$tmp" "$settings"
      rm -f "$tmp"

      # Plugin sources (e.g. mason-lsp's script) can shell out to
      # user-installed tools like nvim. This activation runs as a systemd
      # service with a minimal fixed PATH, so add the user's package
      # profile explicitly rather than relying on the caller's PATH.
      PATH="${config.home.profileDirectory}/bin:$PATH"
      run ${pkgs.claude-code}/bin/claude plugin marketplace update "${cfg.marketplaceName}"
      for p in ${lib.escapeShellArgs (lib.attrNames cfg.plugins)}; do
        run ${pkgs.claude-code}/bin/claude plugin install -y "$p@${cfg.marketplaceName}"
        run ${pkgs.claude-code}/bin/claude plugin update -y "$p@${cfg.marketplaceName}"
      done
    '';
  };
}
