# niri, a scrollable-tiling compositor, configured through the
# nix-wrapper-modules niri wrapper. The config (KDL, niri's own format) lives
# in the Nix store and is checked with `niri validate` at build time.
#
# niri starts the desktop around it: Noctalia (desktop/noctalia.nix) for the
# launcher, OSD, lock screen, idle, clipboard, polkit and control centre,
# Waybar (desktop/bar.nix) for the bar, and mako (desktop/notifications.nix,
# started on demand) for notifications. Keys drive Noctalia through its IPC
# (`noctalia msg …`) and mako through `makoctl`.
#
# Windows sit in columns on a strip that scrolls sideways; workspaces stack
# vertically and come and go as they're used.
#
# Super+Space launcher, Super+Return terminal, Super+Q close,
# Super+S control centre, Super+, settings, Super+V clipboard,
# Super+Alt+L lock, Super+Shift+E session menu, Super+O overview.
# Super+H/L (or Left/Right) between columns, Super+K (or Up/Down) within one,
# with Shift to move the window instead. Super+drag moves a window,
# Super+right-drag resizes it (niri's defaults).
# Super+N dismiss notifications, Super+Ctrl+N restore the last one,
# Super+Shift+N Do Not Disturb.
{ inputs, config, ... }:
let
  c = config.theme.colors;
  # Waybar's segment colours, which mirror Neovim's status line.
  sl = config.theme.nvim.statusline;
  inherit (config.theme) cursor;
  keyboardLayout = config.keyboard.layout;
in
{
  flake.modules.nixos.niri =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      noctalia = lib.getExe config.wrappers.noctalia.wrapper;
      waybar = lib.getExe config.wrappers.waybar.wrapper;
      makoctl = lib.getExe' pkgs.mako "makoctl";
      ipc = args: ''spawn-sh "${noctalia} msg ${args}"'';
    in
    {
      imports = [ inputs.wrappers.nixosModules.niri ];

      # NixOS's niri module: the login session, portals and the user
      # service. The wrapper points the session files at itself, so the
      # session always gets this config.
      programs.niri = {
        enable = true;
        package = config.wrappers.niri.wrapper;
      };

      environment.systemPackages = [
        # niri runs X11 apps through this when it's on PATH.
        pkgs.xwayland-satellite
      ];

      # Chromium/Electron apps (Spotify and the like) run natively on Wayland
      # instead of through XWayland, which is scaled up blurrily at the 1.25
      # display scale. NixOS's wrappers for these apps read this.
      environment.sessionVariables.NIXOS_OZONE_WL = "1";

      wrappers.niri = {
        enable = true;

        "config.kdl".content = ''
          // ------------------------------------------------------------
          // Monitors, input, session
          // ------------------------------------------------------------
          // The laptop panel; niri would pick 1.5, which is too large.
          output "eDP-1" {
              scale 1.25
          }

          input {
              keyboard {
                  xkb {
                      layout "${keyboardLayout}"
                  }
                  numlock
              }
              touchpad {
                  tap
                  natural-scroll
              }
              // Focus follows the mouse, without scrolling the strip to
              // windows only partly on screen.
              focus-follows-mouse max-scroll-amount="0%"
          }

          cursor {
              xcursor-theme "${cursor.name}"
              xcursor-size ${toString cursor.size}
          }

          // Apps draw no title bars of their own (and so no rounded corners).
          prefer-no-csd
          hotkey-overlay {
              skip-at-startup
          }

          spawn-at-startup "${noctalia}"
          spawn-at-startup "${waybar}"

          // ------------------------------------------------------------
          // Look: theme borders, square corners, shadows, blur
          // ------------------------------------------------------------
          layout {
              gaps 10
              center-focused-column "never"
              default-column-width { proportion 0.5; }

              focus-ring {
                  off
              }
              // From the colour of the active workspace number in Waybar to
              // the palette's secondary.
              border {
                  width 2
                  active-gradient from="${sl.b.fg}" to="${c.secondary}" angle=45
                  inactive-color "${c.outline_variant}"
              }
              shadow {
                  on
                  softness 8
                  spread 2
                  offset x=0 y=2
                  color "${c.shadow}ee"
              }
          }

          blur {
              passes 2
              offset 3
          }

          // Snappy animations: one fast ease-out curve, 150-250 ms.
          animations {
              workspace-switch {
                  duration-ms 250
                  curve "cubic-bezier" 0.05 0.9 0.1 1
              }
              window-open {
                  duration-ms 200
                  curve "cubic-bezier" 0.05 0.9 0.1 1
              }
              window-close {
                  duration-ms 150
                  curve "cubic-bezier" 0.05 0.9 0.1 1
              }
              horizontal-view-movement {
                  duration-ms 250
                  curve "cubic-bezier" 0.05 0.9 0.1 1
              }
              window-movement {
                  duration-ms 200
                  curve "cubic-bezier" 0.05 0.9 0.1 1
              }
              window-resize {
                  duration-ms 200
                  curve "cubic-bezier" 0.05 0.9 0.1 1
              }
              overview-open-close {
                  duration-ms 200
                  curve "cubic-bezier" 0.05 0.9 0.1 1
              }
          }

          // Blur behind see-through windows (the wallpaper shows through).
          window-rule {
              background-effect {
                  blur true
              }
          }

          // Unfocused windows are slightly see-through. (niri can't dim
          // them, and focused windows, fullscreen video included, stay
          // opaque.)
          window-rule {
              match is-active=false
              opacity 0.85
          }

          // Ghostty makes only its own background see-through
          // (apps/ghostty.nix), so its text stays crisp: no window opacity.
          window-rule {
              match app-id=r#"^com\.mitchellh\.ghostty$"#
              opacity 1.0
          }

          // Noctalia's settings window floats.
          window-rule {
              match app-id=r#"^dev\.noctalia\.Noctalia$"#
              open-floating true
              default-column-width { proportion 0.5625; }
              default-window-height { proportion 0.85; }
          }

          // Blur behind Noctalia's panels and Waybar's see-through background.
          layer-rule {
              match namespace="^noctalia-(notification|panel|attached-panel|osd|window-switcher)$"
              match namespace="^waybar$"
              background-effect {
                  blur true
              }
          }

          // Noctalia's backdrop shows in the overview and between workspaces.
          layer-rule {
              match namespace="^noctalia-backdrop$"
              place-within-backdrop true
          }

          // ------------------------------------------------------------
          // Binds
          // ------------------------------------------------------------
          binds {
              // Shell
              Mod+Space { ${ipc "panel-toggle launcher"}; }
              Mod+S { ${ipc "panel-toggle control-center"}; }
              Mod+Comma { ${ipc "settings-toggle"}; }
              Mod+V { ${ipc "panel-toggle clipboard"}; }
              Mod+N { spawn "${makoctl}" "dismiss" "--all"; }
              Mod+Ctrl+N { spawn "${makoctl}" "restore"; }
              Mod+Shift+N { spawn-sh "${makoctl} mode -t do-not-disturb; pkill -RTMIN+8 waybar"; }
              Mod+Alt+L { ${ipc "session lock"}; }
              Mod+Shift+E { ${ipc "panel-toggle session"}; }
              Alt+Tab { ${ipc "window-switcher hold"}; }
              Alt+Shift+Tab { ${ipc "window-switcher hold reverse"}; }
              Mod+O repeat=false { toggle-overview; }

              // Screenshots
              Print { ${ipc "screenshot-region"}; }
              Ctrl+Print { ${ipc "screenshot-fullscreen"}; }
              Alt+Print { ${ipc "screenshot-window"}; }

              // Apps
              Mod+Return { spawn "ghostty"; }
              Mod+T { spawn "ghostty"; }
              Mod+B { spawn "firefox"; }

              // Windows
              Mod+Q repeat=false { close-window; }
              Alt+F4 repeat=false { close-window; }
              Mod+F { maximize-column; }
              Mod+Shift+F { fullscreen-window; }
              Mod+Shift+T { toggle-window-floating; }
              // Cycle the column through a third, half and two thirds wide.
              Mod+R { switch-preset-column-width; }
              // Pull the window into the column on its left, or push it out
              // into a column of its own.
              Mod+J { consume-or-expel-window-left; }

              // Focus and move: arrows or H/K/L (J is above). Left and right
              // go between columns, up and down within one.
              Mod+Left { focus-column-left; }
              Mod+H { focus-column-left; }
              Mod+Right { focus-column-right; }
              Mod+L { focus-column-right; }
              Mod+Up { focus-window-up; }
              Mod+K { focus-window-up; }
              Mod+Down { focus-window-down; }
              Mod+Shift+Left { move-column-left; }
              Mod+Shift+H { move-column-left; }
              Mod+Shift+Right { move-column-right; }
              Mod+Shift+L { move-column-right; }
              Mod+Shift+Up { move-window-up; }
              Mod+Shift+K { move-window-up; }
              Mod+Shift+Down { move-window-down; }

              // Workspaces 1-10 (the first ten, top to bottom)
              ${lib.concatMapStrings (i: ''
                Mod+${toString (lib.mod i 10)} { focus-workspace ${toString i}; }
                Mod+Shift+${toString (lib.mod i 10)} { move-column-to-workspace ${toString i}; }
              '') (lib.range 1 10)}
              Mod+WheelScrollDown cooldown-ms=150 { focus-workspace-down; }
              Mod+WheelScrollUp cooldown-ms=150 { focus-workspace-up; }

              // Media keys, through Noctalia so its OSD shows the level
              XF86AudioRaiseVolume allow-when-locked=true { ${ipc "volume-up"}; }
              XF86AudioLowerVolume allow-when-locked=true { ${ipc "volume-down"}; }
              XF86AudioMute allow-when-locked=true { ${ipc "volume-mute"}; }
              XF86AudioMicMute allow-when-locked=true { ${ipc "mic-mute"}; }
              XF86MonBrightnessUp allow-when-locked=true { ${ipc "brightness-up"}; }
              XF86MonBrightnessDown allow-when-locked=true { ${ipc "brightness-down"}; }
              XF86AudioPlay allow-when-locked=true { ${ipc "media toggle"}; }
              XF86AudioPause allow-when-locked=true { ${ipc "media toggle"}; }
              XF86AudioNext allow-when-locked=true { ${ipc "media next"}; }
              XF86AudioPrev allow-when-locked=true { ${ipc "media previous"}; }
          }
        '';
      };
    };
}
