{
  config,
  pkgs,
  lib,
  ...
}: let
  cfg = config.modules.apps.pi;
  pi = config.programs.pi-coding-agent;
  examples = "${pi.package}/lib/node_modules/pi-monorepo/examples/extensions";
  agentDir = lib.removePrefix "${config.home.homeDirectory}/" pi.configDir;

  # Models of the `anthropic` provider bill Pi's own login as extra usage.
  # Models of the `claude-bridge` provider run through Claude Code and draw
  # from the subscription limits.
  bridge = id: "claude-bridge/${id}";

  # The example agents pin `anthropic` models. Point them at the bridge.
  subagents = pkgs.runCommand "pi-subagents" {} ''
    cp -r ${examples}/subagent/agents $out
    chmod -R u+w $out
    substituteInPlace $out/scout.md \
      --replace-fail "model: claude-haiku-4-5" "model: ${bridge "claude-haiku-5-5"}"
    substituteInPlace $out/planner.md $out/reviewer.md $out/worker.md \
      --replace-fail "model: claude-sonnet-4-5" "model: ${bridge "claude-sonnet-5-5"}"
  '';

  # Registers the language servers that Neovim enables with pi-lsp-adapter.
  # It uses the same generator as the mason-lsp Claude Code plugin.
  masonLsp = pkgs.runCommand "pi-mason-lsp" {} ''
    mkdir $out
    cp ${./pi-mason-lsp.ts} $out/index.ts
    cp ${./claude/plugins/mason-lsp/generate.lua} $out/generate.lua
  '';
in {
  options.modules.apps.pi = {
    enable = lib.mkEnableOption "Enable the Pi coding agent";
  };

  config = lib.mkIf cfg.enable {
    programs.pi-coding-agent = {
      enable = true;
      # Pi installs npm packages from `packages` at startup.
      extraPackages = [pkgs.nodejs_22];
      # Pi writes /settings changes and `pi install` entries to settings.json.
      mutableSettings = true;
      settings = {
        defaultProvider = "claude-bridge";
        defaultModel = "claude-opus-5-5";
        defaultThinkingLevel = "high";
        theme = "dark";
        # Pin the version. Pi updates an unpinned npm package by itself.
        packages = [
          "npm:pi-claude-bridge@0.13.4"
          # Compare the built-in server list in pi-mason-lsp.ts when you change this version.
          "npm:pi-lsp-adapter@0.2.1"
        ];
        # Share skills with Claude Code instead of keeping a second copy.
        skills = ["~/.claude/skills"];
        prompts = ["${examples}/subagent/prompts"];
        extensions = [
          "${examples}/permission-gate.ts"
          "${examples}/protected-paths.ts"
          "${examples}/plan-mode"
          "${examples}/todo.ts"
          "${examples}/subagent"
          "${examples}/questionnaire.ts"
          "${examples}/notify.ts"
          "${masonLsp}"
        ];
      };
    };

    home.file = {
      # Pi reads CLAUDE.md from its agent directory. Link to the Claude Code
      # copy so both harnesses get the same global instructions.
      "${agentDir}/CLAUDE.md".source =
        config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/.claude/CLAUDE.md";

      # The subagent extension reads agent definitions from <agent-dir>/agents.
      "${agentDir}/agents".source = subagents;

      "${agentDir}/mcp.json".text = builtins.toJSON {
        mcpServers.nixos.command = lib.getExe pkgs.mcp-nixos;
      };

      # The Agent SDK bundles a prebuilt claude binary that does not run on
      # NixOS. Use the nixpkgs build instead.
      "${agentDir}/claude-bridge.json".text = builtins.toJSON {
        provider = {
          pathToClaudeCodeExecutable = lib.getExe pkgs.claude-code;
          plan = "max";
        };
      };
    };
  };
}
