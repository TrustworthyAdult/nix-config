# Noctalia (v5): the desktop shell on top of Hyprland, minus the bar and app
# notifications. That means the launcher, OSD, lock screen and idle,
# clipboard history, polkit prompts, the session menu, and the control
# centre with its network, Bluetooth, audio, calendar and power tabs.
#
# The bar is Waybar (desktop/bar.nix), whose segments open these panels, and
# app notifications go to mako (desktop/notifications.nix).
#
# Configured through the nix-wrapper-modules noctalia wrapper: the config
# below lives in the Nix store, and anything changed in Noctalia's Settings
# window is saved on top of it in ~/.local/state/noctalia/settings.toml.
#
# Colours: the theme's Noctalia palette (`theme.noctalia`), built in or
# from its community catalogue (fetched from api.noctalia.dev on first
# start, then cached in ~/.local/state/noctalia). Noctalia's built-in
# templates then apply it to GTK 3/4 and Qt.
{ inputs, config, ... }:
let
  inherit (config.theme) font wallpaper;
  palette = config.theme.noctalia;
  paletteKey = if palette.source == "builtin" then "builtin" else "community_palette";
in
{
  flake.modules.nixos.noctalia =
    { config, ... }:
    {
      imports = [ inputs.wrappers.nixosModules.noctalia ];

      wrappers.noctalia = {
        enable = true;

        settings = {
          theme = {
            mode = "dark";
            inherit (palette) source;
            ${paletteKey} = palette.name;
            templates = {
              enable_builtin_templates = true;
              builtin_ids = [
                "gtk3"
                "gtk4"
                "qt"
              ];
              # Firefox, through the Pywalfox extension (apps/firefox.nix).
              # Fetched from api.noctalia.dev on first start, then cached.
              enable_community_templates = true;
              community_ids = [ "pywalfox" ];
            };
          };

          shell = {
            # The terminal font (see theme.nix), named explicitly since there
            # is no system-wide font, and square corners on every
            # panel, popup, button and field.
            font_family = font.ui.family;
            corner_radius_scale = 0;
            polkit_agent = true;
            telemetry_enabled = false;
            # Panels, popups and the launcher open 1.5x faster than default.
            animation.speed = 1.5;
            # With no Noctalia bar to attach to, panels float on screen.
            panel = {
              control_center_placement = "floating";
              session_placement = "floating";
              wallpaper_placement = "floating";
              control_center_position = "top_right";
            };
          };

          # Quick lock/unlock instead of a 1.5 s transition effect, over a
          # blurred, tinted snapshot of the desktop.
          lockscreen = {
            transition = [ "fade" ];
            transition_duration = 300;
            blurred_desktop = true;
            blur_intensity = 0.6;
            tint_intensity = 0.35;
          };

          # The theme's wallpaper (a store path, copied from the repo), cropped
          # to fill the screen, on the palette's background colour.
          wallpaper = {
            enabled = true;
            fill_mode = "crop";
            fill_color = "surface";
            default.path = "${wallpaper}";
          };

          # Waybar is the bar (desktop/bar.nix).
          bar.main.enabled = false;

          # mako owns org.freedesktop.Notifications (desktop/notifications.nix).
          # Noctalia's own toasts (screenshots, reminders) still show.
          notification.enable_daemon = false;
          control_center.hidden_tabs = [ "notifications" ];

          idle.behavior = {
            lock = {
              enabled = true;
              timeout = 300;
              action = "lock";
            };
            screen-off = {
              enabled = true;
              timeout = 330;
              action = "screen_off";
            };
          };
        };
      };

      environment.systemPackages = [ config.wrappers.noctalia.wrapper ];

      # Its network, Bluetooth, battery and power-profile panels use the
      # services in system/networking.nix, bluetooth.nix and power.nix.

      # Its notification sounds come from the freedesktop sound theme.
      xdg.sounds.enable = true;
    };
}
