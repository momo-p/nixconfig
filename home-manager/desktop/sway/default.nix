{
  config,
  lib,
  pkgs,
  ...
}: let
  monitors = import ./monitors.nix;
  inherit (monitors) main sub mainMode;

  modifier = "Mod4";
  terminal = "kitty";
  rofi = "${pkgs.rofi}/bin/rofi";
  playerctl = "${pkgs.playerctl}/bin/playerctl";
  # captures the whole output to a tmp file, crops/edits it in satty; saving pins the result
  annotate = pkgs.writeShellScript "screenshot-annotate" ''
    dir=$(mktemp -d)
    trap 'rm -rf "$dir"' EXIT
    ${pkgs.sway-contrib.grimshot}/bin/grimshot save "$1" "$dir/shot.png" || exit
    ${pkgs.satty}/bin/satty --filename "$dir/shot.png" --output-filename "$dir/edited.png" --app-id com.gabm.satty --initial-tool crop \
      --copy-command ${pkgs.wl-clipboard}/bin/wl-copy --actions-on-enter save-to-clipboard --early-exit
    [ -f "$dir/edited.png" ] || exit 0
    ${pkgs.swayimg}/bin/swayimg --appid screenshot-pin -e 'swayimg.text.visible = false' "$dir/edited.png"
  '';
  # toggles a wf-recorder capture with desktop audio; a second press of either bind stops it
  record = pkgs.writeShellScript "screen-record" ''
    ${pkgs.procps}/bin/pkill -INT -x wf-recorder && exit 0
    case $1 in
      area) geom=$(${pkgs.slurp}/bin/slurp) || exit 0; target=(-g "$geom") ;;
      *) target=(-o "$(swaymsg -t get_outputs | ${pkgs.jq}/bin/jq -r '.[] | select(.focused).name')") ;;
    esac
    mkdir -p ~/Videos
    file=~/Videos/rec-$(date +%Y%m%d-%H%M%S).mp4
    ${pkgs.libnotify}/bin/notify-send -t 1000 "Recording" "Press again to stop"
    sleep 1
    ${pkgs.wf-recorder}/bin/wf-recorder "''${target[@]}" --audio="$(${pkgs.pulseaudio}/bin/pactl get-default-sink).monitor" -f "$file"
    ${pkgs.libnotify}/bin/notify-send "Recording saved" "$file"
  '';
  menu = "${rofi} -show drun";

  # quickshell keys instances by the literal path the shell was started with
  qsIpc = "${pkgs.quickshell}/bin/quickshell ipc -p ${config.xdg.configFile."quickshell".source}";

  cursor = import ../cursor/switcher.nix {inherit config pkgs;};

  dirs = [
    ["Left" "left"]
    ["Right" "right"]
    ["Up" "up"]
    ["Down" "down"]
  ];

  wsKey = n:
    if n == 10
    then "0"
    else toString n;
  wsNum = n: toString n;
  altNum = n: "0${toString n}";

  keyGroups = [
    {
      name = "Apps";
      keys = [
        ["${modifier}+d" "exec ${menu}" "Launcher"]
        ["Ctrl+Alt+t" "exec ${terminal}" "Terminal"]
        ["${modifier}+v" "exec ${rofi} -show clip" "Clipboard history"]
        ["${modifier}+slash" "exec ${rofi} -show keysheet" "This cheatsheet"]
        ["${modifier}+Shift+e" "exec ${rofi} -show power" "Power menu"]
      ];
    }
    {
      name = "Media";
      keys = [
        ["XF86AudioPlay" "exec ${playerctl} play-pause" "Play / pause"]
        ["XF86AudioNext" "exec ${playerctl} next" "Next track"]
        ["XF86AudioPrev" "exec ${playerctl} previous" "Previous track"]
        ["XF86AudioStop" "exec ${playerctl} stop" "Stop"]
      ];
    }
    {
      name = "Shell";
      keys = [
        ["${modifier}+n" "exec ${qsIpc} call notifications toggle" "Notification history"]
        ["${modifier}+Shift+f" "exec ${qsIpc} call focus toggle" "Focus mode"]
      ];
    }
    {
      name = "Windows";
      keys =
        [
          ["${modifier}+q" "kill" "Close window"]
          ["${modifier}+f" "fullscreen toggle" "Fullscreen"]
          ["${modifier}+s" "floating toggle" "Float"]
          ["${modifier}+t" "sticky toggle" "Sticky"]
          ["${modifier}+b" "splith" "Split horizontal"]
          ["${modifier}+Shift+b" "splitv" "Split vertical"]
          ["${modifier}+Ctrl+r" "mode resize" "Resize mode"]
          ["${modifier}+grave" "scratchpad show" "Scratchpad"]
          ["${modifier}+Shift+grave" "move scratchpad" "Send to scratchpad"]
          ["${modifier}+bracketleft" "focus left" "Focus left"]
          ["${modifier}+bracketright" "focus right" "Focus right"]
        ]
        ++ map (d: ["${modifier}+${builtins.elemAt d 0}" "focus ${builtins.elemAt d 1}" "Focus ${builtins.elemAt d 1}"]) dirs
        ++ map (d: ["${modifier}+Shift+${builtins.elemAt d 0}" "move ${builtins.elemAt d 1}" "Move ${builtins.elemAt d 1}"]) dirs;
    }
    {
      name = "Workspaces";
      keys =
        [
          ["${modifier}+braceleft" "workspace prev_on_output" "Previous workspace"]
          ["${modifier}+braceright" "workspace next_on_output" "Next workspace"]
          ["Alt+Left" "workspace prev_on_output" "Previous workspace"]
          ["Alt+Right" "workspace next_on_output" "Next workspace"]
        ]
        ++ lib.concatMap (n: [
          ["${modifier}+${wsKey n}" "workspace number ${wsNum n}" "Workspace ${wsNum n}"]
          ["${modifier}+Alt+${wsKey n}" "workspace number ${altNum n}" "Workspace ${altNum n}"]
          ["${modifier}+Shift+${wsKey n}" "move container to workspace number ${wsNum n}" "Move to workspace ${wsNum n}"]
          ["${modifier}+Shift+Alt+${wsKey n}" "move container to workspace number ${altNum n}" "Move to workspace ${altNum n}"]
        ]) (lib.range 1 10);
    }
    {
      name = "Screen";
      keys = [
        ["Print" "exec ${annotate} output" "Screenshot and edit"]
        ["${modifier}+Shift+s" "exec ${annotate} output" "Screenshot and edit"]
        ["Shift+Print" "exec ${annotate} screen" "Screenshot all screens and edit"]
        ["${modifier}+Print" "exec grimshot save area ~/Pictures/shot-$(date +%Y%m%d-%H%M%S).png" "Screenshot area to file"]
        ["Ctrl+Print" "exec ${record} output" "Record screen with audio (again to stop)"]
        ["Ctrl+Shift+Print" "exec ${record} area" "Record area with audio (again to stop)"]
        ["${modifier}+Shift+r" "exec ${record} output" "Record screen with audio (again to stop)"]
        ["${modifier}+Alt+r" "exec ${record} area" "Record area with audio (again to stop)"]
        ["${modifier}+w" "exec ${rofi} -show wallpaper" "Wallpaper picker"]
        ["${modifier}+Shift+w" "exec ${pkgs.wpaperd}/bin/wpaperctl next" "Next wallpaper"]
        ["${modifier}+c" "exec ${rofi} -show cursor" "Cursor picker"]
        ["${modifier}+Shift+l" "exec ${pkgs.swaylock-plugin}/bin/swaylock-plugin" "Lock screen"]
        ["${modifier}+r" "reload" "Reload sway"]
      ];
    }
  ];

  binds = lib.concatMap (g:
    map (k: {
      key = builtins.elemAt k 0;
      cmd = builtins.elemAt k 1;
      desc = builtins.elemAt k 2;
      grp = g.name;
    })
    g.keys)
  keyGroups;
in {
  xdg.configFile."sway/keys.tsv".text =
    lib.concatMapStringsSep "\n"
    (b: "${lib.replaceStrings ["Mod4"] ["Mod"] b.key}\t${b.desc}\t${b.grp}")
    binds;

  imports = [
    ./kanshi.nix
    ./wallpaper.nix
    ./xdg.nix
    ./rofi.nix
    ./weather.nix
    ./calendar.nix
    ./cover.nix
    ./quickshell
  ];

  home.packages = with pkgs; [
    tmux

    sway-contrib.grimshot
    slurp

    wl-clipboard

    polkit_gnome

    glib
    viewnior

    mpvpaper
  ];

  programs = {
    swaylock = {
      enable = true;
      package = pkgs.swaylock-plugin;
      settings = {
        command = "${pkgs.mpvpaper}/bin/mpvpaper all -o \"loop --no-resume-playback\" ${./idling.mp4} >/dev/null 2>/dev/null";
        indicator-idle-visible = true;
        indicator-radius = 75;
        indicator-thickness = 7;
      };
    };
  };

  services = {
    cliphist.enable = true;
    gnome-keyring = {
      enable = true;
      components = ["secrets"];
    };
    swayidle = {
      enable = true;
      timeouts = [
        {
          timeout = 250;
          command = "${pkgs.swaylock-plugin}/bin/swaylock-plugin";
        }
      ];
    };
  };

  # swayidle only sees fullscreen inhibits; this blocks idle while any app plays audio.
  systemd.user.services.wayland-pipewire-idle-inhibit = {
    Unit = {
      Description = "Inhibit Wayland idle while audio plays";
      PartOf = [config.wayland.systemd.target];
      After = [config.wayland.systemd.target];
    };
    Service = {
      ExecStart = "${pkgs.wayland-pipewire-idle-inhibit}/bin/wayland-pipewire-idle-inhibit";
      Restart = "on-failure";
    };
    Install.WantedBy = [config.wayland.systemd.target];
  };

  wayland.windowManager.sway = {
    enable = true;
    package = pkgs.swayfx;
    checkConfig = false;
    wrapperFeatures.gtk = true;
    systemd.xdgAutostart = true;

    config = {
      inherit modifier terminal menu;
      defaultWorkspace = "workspace number 1";
      focus = {
        followMouse = false;
        mouseWarping = false;
      };
      startup = [
        {command = "exec ${pkgs.wl-clipboard}/bin/wl-paste --watch ${pkgs.cliphist}/bin/cliphist store";}
        {command = "exec ${pkgs.polkit_gnome}/libexec/polkit-gnome-authentication-agent-1";}
        {command = "exec ${cursor} --restore";}
      ];

      bars = [];

      output.eDP-1.scale = "1.0";
      output."${main}".mode = mainMode;
      keybindings = lib.listToAttrs (map (b: lib.nameValuePair b.key b.cmd) binds);

      modes.resize = {
        Left = "resize shrink width 20px";
        Right = "resize grow width 20px";
        Up = "resize shrink height 20px";
        Down = "resize grow height 20px";
        Escape = "mode default";
        Return = "mode default";
      };
    };
    extraConfig = ''
      default_border none
      default_floating_border none

      blur enable
      blur_passes 1
      blur_radius 5

      corner_radius 16
      smart_corner_radius enable

      default_dim_inactive 0.15
      dim_inactive_colors.unfocused #14161FFF

      shadows enable
      shadows_on_csd enable
      shadow_blur_radius 40
      shadow_color #14161F66

      gaps outer 4
      gaps inner 10

      # matches WlrLayershell.namespace in the quickshell config
      layer_effects "quickshell-bar" {
        blur enable;
        blur_ignore_transparent enable;
        corner_radius 18;
      }

      layer_effects "quickshell-popup" {
        blur enable;
        blur_ignore_transparent enable;
        shadows enable;
        corner_radius 24;
      }

      # the only panel that resizes, and swayfx draws its shadow at the old size
      layer_effects "quickshell-rail" {
        blur enable;
        blur_ignore_transparent enable;
        corner_radius 22;
      }

      layer_effects "notifications" {
        blur enable;
        blur_ignore_transparent enable;
        corner_radius 18;
      }

      layer_effects "rofi" {
        blur enable;
        blur_ignore_transparent enable;
        corner_radius 24;
      }

      # gamepad input never resets the wayland idle timer
      for_window [all] inhibit_idle fullscreen

      for_window [app_id="firefox-*" title="^Picture-in-Picture$"] \
        floating enable, move position 16 70, sticky enable

      for_window [app_id="screenshot-pin"] floating enable, sticky enable, border none
      for_window [app_id="com.gabm.satty"] floating enable, resize set 80 ppt 80 ppt, move position center

      for_window [class="steam" title="^Friends List$"] floating enable
      for_window [class="steam" title=".* - Chat"] floating enable
      for_window [title="^Steam Keyboard$"] floating enable

      workspace 1 output "${main}"
      workspace 2 output "${main}"
      workspace 3 output "${main}"
      workspace 4 output "${main}"
      workspace 5 output "${main}"
      workspace 6 output "${main}"
      workspace 7 output "${main}"
      workspace 8 output "${main}"
      workspace 9 output "${main}"
      workspace 10 output "${main}"

      workspace 01 output "${sub}"
      workspace 02 output "${sub}"
      workspace 03 output "${sub}"
      workspace 04 output "${sub}"
      workspace 05 output "${sub}"
      workspace 06 output "${sub}"
      workspace 07 output "${sub}"
      workspace 08 output "${sub}"
      workspace 09 output "${sub}"
      workspace 010 output "${sub}"
    '';
  };
}
