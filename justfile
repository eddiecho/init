nixos_cmd := if os() == "macos" { "darwin-rebuild" } else { "nixos-rebuild" }

# nom has no option to hide build logs. This filter removes the build log
# events (type 101) from the internal-json stream before nom reads it.
drop_build_logs := "rg --line-buffered -v '^@nix \\{\"action\":\"result\",.*\"type\":101\\}$'"

default: nixos

gc:
    nix-collect-garbage -d

clean: gc
    sudo nix-env --delete-generations old --profile /nix/var/nix/profiles/system
    nix-store --optimize

nvim:
    git update-index --skip-worktree static/nvim/nvim-pack-lock.json
    ln -sfn {{ justfile_directory() }}/static/nvim ~/.config/nvim

claude:
    #!/usr/bin/env bash
    mkdir -p "$HOME/.claude"
    # we do this per file because claude dumps a ton of stuff by default
    for f in {{ justfile_directory() }}/static/claude/*; do
        ln -sfn "$f" "$HOME/.claude/$(basename "$f")"
    done
    # Must run before `nixos-rebuild switch`: the claude home-manager module's
    # activation registers the marketplace and installs/updates its plugins,
    # and it needs this symlink in place first. The name must match
    # claudeMarketplaceName in config.json, which the module also reads.
    marketplace_name=$(jq -r '.claudeMarketplaceName' {{ justfile_directory() }}/config.json)
    ln -sfn {{ justfile_directory() }}/static/claude-marketplace "$HOME/.claude/${marketplace_name}-marketplace"

wallpaper_id := replace_regex(read(justfile_directory() / "static/hypr/parts/wallpaper.lua"), '(?s).*return "([0-9]+)".*', '$1')

# Download Wallpaper Engine (for its assets folder) and the wallpaper set in
# static/hypr/parts/wallpaper.lua. The steamUsername account in config.json
# must own Wallpaper Engine.
wallpaper:
    #!/usr/bin/env bash
    set -euo pipefail
    user=$(jq -r '.steamUsername // ""' "{{ justfile_directory() }}/config.json")
    if [ -z "$user" ]; then
        echo "error: set steamUsername in config.json" >&2
        exit 1
    fi
    steamcmd +@sSteamCmdForcePlatformType windows +login "$user" +app_update 431960 +workshop_download_item 431960 {{ wallpaper_id }} +quit

hypr-luarc:
    #!/usr/bin/env bash
    if [ -e "$HOME/.config/hypr/.luarc.json" ]; then
        ln -sfn "$HOME/.config/hypr/.luarc.json" "{{ justfile_directory() }}/static/hypr/.luarc.json"
    else
        rm -f "{{ justfile_directory() }}/static/hypr/.luarc.json"
    fi

sync-nvim-to-win:
    #!/usr/bin/env bash
    if [ -n "${WIN_HOME_DIR:-}" ]; then
        cp -r static/nvim "$WIN_HOME_DIR/AppData/Local"
    fi

nixos: nvim claude sync-nvim-to-win && hypr-luarc
    #!/usr/bin/env bash
    set -euo pipefail
    git update-index --skip-worktree config.json
    sudo -v
    sudo env "PATH=$PATH" {{ nixos_cmd }} switch --flake .#${NIXOS_FLAKE_NAME} --log-format internal-json |& {{ drop_build_logs }} | nom --json

build:
    #!/usr/bin/env bash
    set -euo pipefail
    sudo -v
    sudo env "PATH=$PATH" {{ nixos_cmd }} build --flake .#${NIXOS_FLAKE_NAME} --log-format internal-json |& {{ drop_build_logs }} | nom --json

fmt:
    nix fmt .

# Installer ISO from hosts/x86_64-linux/iso. The image is at result/iso/*.iso.
iso:
    nix build .#nixosConfigurations.iso.config.system.build.isoImage

# Standalone home-manager only — for hosts/home/<system>/<name> machines
# with no NixOS/darwin system config of their own. See hosts/home/README.md.
home HOME_CONFIG:
    home-manager switch --flake .#{{ HOME_CONFIG }}

run TOOL_NAME:
    nix run .#tools.x86_64-linux.${{ TOOL_NAME }}

update *inputs:
    # no updates without being on HEAD
    git pull --rebase
    nix flake update {{ inputs }}

# Update all flake inputs except SKIP, e.g. when a forge is down.
update-except +SKIP:
    #!/usr/bin/env bash
    set -euo pipefail
    git pull --rebase
    inputs=$(SKIP="{{ SKIP }}" nix eval --raw --impure --expr '
      let
        all = builtins.attrNames (builtins.fromJSON (builtins.readFile ./flake.lock)).nodes.root.inputs;
        skip = builtins.filter (x: builtins.isString x && x != "") (builtins.split " " (builtins.getEnv "SKIP"));
        unknown = builtins.filter (x: !(builtins.elem x all)) skip;
      in
        if unknown != [] then throw "unknown flake inputs: ${toString unknown}"
        else toString (builtins.filter (n: !(builtins.elem n skip)) all)')
    nix flake update $inputs

repair:
    sudo nix-store --verify --check-contents --repair
