{
  config,
  pkgs,
  lib,
  ...
}: let
  cfg = config.modules.hyprland;

  # Hyprland reports Lua dispatchers as opaque IDs.
  # The bind description is the only readable text for a bind.
  hypr-cheatsheet = pkgs.writeShellApplication {
    name = "hypr-cheatsheet";
    runtimeInputs = with pkgs; [jq vicinae hyprland util-linux];
    text = ''
      hyprctl binds -j | jq -r '
        def mods($m):
          [ [64, "SUPER"], [4, "CTRL"], [8, "ALT"], [1, "SHIFT"] ]
          | map(select(($m / .[0] | floor) % 2 == 1) | .[1]);
        def keyname:
          if .key != "" then
            { "Super_L": "SUPER tap", "escape": "ESC",
              "mouse:272": "LMB drag", "mouse:273": "RMB drag",
              "mouse_down": "Scroll down", "mouse_up": "Scroll up" }[.key] // .key
          else
            { "10": "1", "11": "2", "12": "3", "13": "4", "14": "5",
              "15": "6", "16": "7", "17": "8", "18": "9", "19": "0",
              "20": "-", "21": "=" }[.keycode | tostring] // "code:\(.keycode)"
          end;
        .[]
        | (if .submap != "" then "\(.submap) › " else "" end) as $prefix
        | ($prefix + ((mods(.modmask) + [keyname]) | join(" + "))) as $combo
        | (if .description != "" then .description else .dispatcher end) as $desc
        | "\($combo)\t\($desc)"
      ' | column -t -s $'\t' | vicinae dmenu -n "Hyprland binds" -p "Search binds" -W 900 -H 600 >/dev/null
    '';
  };
in {
  config = lib.mkIf cfg.enable {
    home.packages = with pkgs; [
      hyprland
      xwayland
      xrdb # load ~/.Xresources into XWayland
      waybar # status bar
      hyprshot # take screenshots
      hyprlock # lock screen
      hypridle # idle daemon (whatever that means?)
      linux-wallpaperengine
      steamcmd # for wallpaper engine assets
      swaynotificationcenter # swaync
      vicinae # command pallete
      hypr-cheatsheet
    ];
  };
}
