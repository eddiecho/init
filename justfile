nixos_cmd := if os() == "macos" { "darwin-rebuild" } else { "nixos-rebuild" }

# A machine that has not switched to this config yet has no doas. Use sudo there.
priv := `command -v doas >/dev/null 2>&1 && echo doas || echo sudo`

# nom has no option to hide build logs. This filter removes the build log
# events (type 101) from the internal-json stream before nom reads it.
# The string has no single quote, so it can sit inside the bash -c '...' below.
drop_build_logs := 'rg --line-buffered -v "^@nix \{\"action\":\"result\",.*\"type\":101\}$"'

# sudo sets SUDO_USER, SUDO_UID and SUDO_GID. doas does not. Nix and libgit2
# read them to accept a repository and a $HOME that the calling user owns.
as_root := priv + ' env "PATH=$PATH" SUDO_USER=$(id -un) SUDO_UID=$(id -u) SUDO_GID=$(id -g)'

# doas writes its password prompt to stdout. The pipeline must run inside the
# doas shell. A pipe on the doas command hides the prompt.
rebuild_pipeline := "set -o pipefail; " + nixos_cmd + " $0 --flake .#$NIXOS_FLAKE_NAME --log-format internal-json |& " + drop_build_logs + " | nom --json"

default: nixos

gc:
    nix-collect-garbage -d

clean: gc
    {{ priv }} nix-env --delete-generations old --profile /nix/var/nix/profiles/system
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
    {{ as_root }} bash -c '{{ rebuild_pipeline }}' switch

build:
    #!/usr/bin/env bash
    set -euo pipefail
    {{ as_root }} bash -c '{{ rebuild_pipeline }}' build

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
    {{ priv }} nix-store --verify --check-contents --repair
