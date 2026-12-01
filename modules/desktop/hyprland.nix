# Hyprland, configured in Lua through the nix-wrapper-modules hyprland
# wrapper. The config lives in the Nix store and is checked with
# `Hyprland --verify-config` at build time.
#
# Hyprland starts the desktop around it: Noctalia (desktop/noctalia.nix) for
# the launcher, OSD, lock screen, idle, clipboard, polkit and control centre,
# Waybar (desktop/bar.nix) for the bar, and mako (desktop/notifications.nix,
# started on demand) for notifications. Keys drive Noctalia through its IPC
# (`noctalia msg …`) and mako through `makoctl`.
#
# Super+Space launcher, Super+Return terminal, Super+Q close,
# Super+S control centre, Super+, settings, Super+V clipboard,
# Super+Alt+L lock, Super+Shift+E session menu.
# Super+N dismiss notifications, Super+Ctrl+N restore the last one,
# Super+Shift+N Do Not Disturb.
{ inputs, config, ... }:
let
  c = config.theme.colors;
  # Waybar's segment colours, which mirror Neovim's status line.
  sl = config.theme.nvim.statusline;
  inherit (config.theme) cursor;
  keyboardLayout = config.keyboard.layout;
  rgb = hex: "rgb(${builtins.substring 1 6 hex})";
in
{
  flake.modules.nixos.hyprland =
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
    in
    {
      imports = [ inputs.wrappers.nixosModules.hyprland ];

      programs.hyprland = {
        enable = true;
        package = config.wrappers.hyprland.wrapper;
      };

      # Chromium/Electron apps (Spotify and the like) run natively on Wayland
      # instead of through XWayland, which Hyprland scales up blurrily at the
      # 1.25 display scale. NixOS's wrappers for these apps read this.
      environment.sessionVariables.NIXOS_OZONE_WL = "1";

      wrappers.hyprland = {
        enable = true;

        # The login session runs `start-hyprland`, a watchdog that finds
        # `Hyprland` on PATH. Point it at the wrapped binary instead, so the
        # session always gets this config.
        buildCommand.sessionUsesWrapper = {
          after = [ "symlinkScript" ];
          data = ''
            session="$out/share/wayland-sessions/hyprland.desktop"
            target=$(readlink -f "$session")
            rm "$session"
            sed 's|^Exec=.*|Exec=${pkgs.hyprland}/bin/start-hyprland --path '"$out"'/bin/Hyprland|' \
              "$target" > "$session"
          '';
        };

        configFile = ''
          local mod = "SUPER"
          local terminal = "ghostty"
          local ipc = "${noctalia} msg "

          ----------------------------------------------------------------
          -- Monitors and session
          ----------------------------------------------------------------
          -- "auto" picks 1.5 on this 1080p laptop panel, which is too large.
          hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1.25 })

          hl.env("XCURSOR_THEME", "${cursor.name}")
          hl.env("XCURSOR_SIZE", "${toString cursor.size}")

          hl.on("hyprland.start", function()
            hl.exec_cmd("${noctalia}")
            hl.exec_cmd("${waybar}")
          end)

          ----------------------------------------------------------------
          -- Look: theme borders, Noctalia's recommended decoration
          ----------------------------------------------------------------
          hl.config({
            general = {
              gaps_in = 5,
              gaps_out = 10,
              border_size = 2,
              col = {
                -- From the colour of the active workspace number in Waybar to
                -- the palette's yellow.
                active_border = {
                  colors = { "${rgb sl.b.fg}", "${rgb c.secondary}" },
                  angle = 45,
                },
                inactive_border = "${rgb c.outline_variant}",
              },
              layout = "dwindle",
            },
            decoration = {
              -- Square corners everywhere.
              rounding = 0,
              -- Slightly see-through windows, more so when unfocused, with the
              -- blur below showing through.
              active_opacity = 0.95,
              inactive_opacity = 0.85,
              -- And slightly dimmed.
              dim_inactive = true,
              dim_strength = 0.1,
              shadow = {
                enabled = true,
                range = 4,
                render_power = 3,
                color = 0xee${builtins.substring 1 6 c.shadow},
              },
              blur = {
                enabled = true,
                xray = true,
                size = 3,
                passes = 2,
                vibrancy = 0.1696,
              },
            },
            animations = { enabled = true },
            dwindle = { preserve_split = true },
            misc = {
              -- Noctalia draws the wallpaper.
              force_default_wallpaper = 0,
              disable_hyprland_logo = true,
              disable_splash_rendering = true,
            },
            input = {
              kb_layout = "${keyboardLayout}",
              numlock_by_default = true,
              follow_mouse = 1,
              touchpad = { natural_scroll = true },
            },
          })

          -- Snappy animations: one fast ease-out curve, everything 100-250ms
          -- (speed is in tenths of a second). Windows pop in slightly
          -- rather than growing from nothing.
          hl.curve("snap", { type = "bezier", points = { {0.05, 0.9}, {0.1, 1} } })
          hl.animation({ leaf = "global", enabled = true, speed = 2, bezier = "snap" })
          hl.animation({ leaf = "windowsIn", enabled = true, speed = 2, bezier = "snap", style = "popin 90%" })
          hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.5, bezier = "snap", style = "popin 90%" })
          hl.animation({ leaf = "windowsMove", enabled = true, speed = 2, bezier = "snap" })
          hl.animation({ leaf = "fade", enabled = true, speed = 1.5, bezier = "snap" })
          hl.animation({ leaf = "border", enabled = true, speed = 2, bezier = "snap" })
          hl.animation({ leaf = "layers", enabled = true, speed = 1.5, bezier = "snap", style = "fade" })
          hl.animation({ leaf = "workspaces", enabled = true, speed = 2.5, bezier = "snap", style = "slide" })
          hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 2, bezier = "snap", style = "slidevert" })

          hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

          ----------------------------------------------------------------
          -- Noctalia surfaces: it animates them itself, so drop Hyprland's
          -- layer animations; blur behind them; float its settings window.
          ----------------------------------------------------------------
          local noctaliaLayers = "^noctalia-(bar-.+|notification|dock|panel|attached-panel|osd|window-switcher)$"
          hl.layer_rule({ name = "noctalia-no-anim", match = { namespace = noctaliaLayers }, no_anim = true })
          hl.layer_rule({
            name = "noctalia-blur",
            match = { namespace = noctaliaLayers },
            ignore_alpha = 0.5,
            blur = true,
            blur_popups = true,
          })
          hl.window_rule({
            name = "noctalia-settings",
            match = { class = "dev.noctalia.Noctalia" },
            float = true,
            size = "monitor_w*0.5625 monitor_h*0.85",
          })

          -- Fullscreen windows (video, games) stay fully opaque.
          hl.window_rule({ name = "opaque-fullscreen", match = { fullscreen = true }, opaque = true })

          -- Ghostty makes only its own background see-through (apps/ghostty.nix),
          -- so its text stays crisp: exempt it from the window opacity above.
          hl.window_rule({ name = "ghostty-opacity", match = { class = "com.mitchellh.ghostty" }, opacity = "1.0 override 1.0 override" })

          -- Blur behind Waybar's see-through background.
          hl.layer_rule({ name = "waybar-blur", match = { namespace = "^waybar$" }, blur = true, ignore_alpha = 0.3 })

          -- Ignore apps asking to maximise themselves.
          hl.window_rule({ name = "suppress-maximize", match = { class = ".*" }, suppress_event = "maximize" })

          ----------------------------------------------------------------
          -- Binds
          ----------------------------------------------------------------
          -- Shell
          hl.bind(mod .. " + Space", hl.dsp.exec_cmd(ipc .. "panel-toggle launcher"))
          hl.bind(mod .. " + S", hl.dsp.exec_cmd(ipc .. "panel-toggle control-center"))
          hl.bind(mod .. " + comma", hl.dsp.exec_cmd(ipc .. "settings-toggle"))
          hl.bind(mod .. " + V", hl.dsp.exec_cmd(ipc .. "panel-toggle clipboard"))
          hl.bind(mod .. " + N", hl.dsp.exec_cmd("${makoctl} dismiss --all"))
          hl.bind(mod .. " + CTRL + N", hl.dsp.exec_cmd("${makoctl} restore"))
          hl.bind(mod .. " + SHIFT + N", hl.dsp.exec_cmd("${makoctl} mode -t do-not-disturb; pkill -RTMIN+8 waybar"))
          hl.bind(mod .. " + ALT + L", hl.dsp.exec_cmd(ipc .. "session lock"))
          hl.bind(mod .. " + SHIFT + E", hl.dsp.exec_cmd(ipc .. "panel-toggle session"))
          hl.bind("ALT + Tab", hl.dsp.exec_cmd(ipc .. "window-switcher hold"))
          hl.bind("ALT + SHIFT + Tab", hl.dsp.exec_cmd(ipc .. "window-switcher hold reverse"))

          -- Screenshots
          hl.bind("Print", hl.dsp.exec_cmd(ipc .. "screenshot-region"))
          hl.bind("CTRL + Print", hl.dsp.exec_cmd(ipc .. "screenshot-fullscreen"))
          hl.bind("ALT + Print", hl.dsp.exec_cmd(ipc .. "screenshot-window"))

          -- Apps
          hl.bind(mod .. " + Return", hl.dsp.exec_cmd(terminal))
          hl.bind(mod .. " + T", hl.dsp.exec_cmd(terminal))
          hl.bind(mod .. " + B", hl.dsp.exec_cmd("firefox"))

          -- Windows
          hl.bind(mod .. " + Q", hl.dsp.window.close())
          hl.bind("ALT + F4", hl.dsp.window.close())
          hl.bind(mod .. " + F", hl.dsp.window.fullscreen({ mode = "maximized" }))
          hl.bind(mod .. " + SHIFT + F", hl.dsp.window.fullscreen())
          hl.bind(mod .. " + SHIFT + T", hl.dsp.window.float({ action = "toggle" }))
          hl.bind(mod .. " + P", hl.dsp.window.pseudo())
          hl.bind(mod .. " + J", hl.dsp.layout("togglesplit"))

          -- Focus and move: arrows or H/K/L (J is togglesplit)
          local dirs = {
            left = { "left", "H" },
            right = { "right", "L" },
            up = { "up", "K" },
            down = { "down" },
          }
          for direction, keys in pairs(dirs) do
            for _, key in ipairs(keys) do
              hl.bind(mod .. " + " .. key, hl.dsp.focus({ direction = direction }))
              hl.bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ direction = direction }))
            end
          end

          -- Workspaces 1-10
          for i = 1, 10 do
            local key = i % 10
            hl.bind(mod .. " + " .. key, hl.dsp.focus({ workspace = i }))
            hl.bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
          end
          hl.bind(mod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
          hl.bind(mod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))

          -- Scratchpad
          hl.bind(mod .. " + grave", hl.dsp.workspace.toggle_special("scratch"))
          hl.bind(mod .. " + SHIFT + grave", hl.dsp.window.move({ workspace = "special:scratch" }))

          -- Drag to move (left button) or resize (right button)
          hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
          hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

          -- Media keys, through Noctalia so its OSD shows the level
          local held = { locked = true, repeating = true }
          hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd(ipc .. "volume-up"), held)
          hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd(ipc .. "volume-down"), held)
          hl.bind("XF86AudioMute", hl.dsp.exec_cmd(ipc .. "volume-mute"), { locked = true })
          hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd(ipc .. "mic-mute"), { locked = true })
          hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd(ipc .. "brightness-up"), held)
          hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd(ipc .. "brightness-down"), held)
          hl.bind("XF86AudioPlay", hl.dsp.exec_cmd(ipc .. "media toggle"), { locked = true })
          hl.bind("XF86AudioPause", hl.dsp.exec_cmd(ipc .. "media toggle"), { locked = true })
          hl.bind("XF86AudioNext", hl.dsp.exec_cmd(ipc .. "media next"), { locked = true })
          hl.bind("XF86AudioPrev", hl.dsp.exec_cmd(ipc .. "media previous"), { locked = true })
        '';
      };
    };
}
