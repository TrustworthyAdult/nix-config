# mako: app notifications, started on demand over D-Bus (Noctalia's own
# notification daemon is off). Plain square boxes in the theme's palette
# roles and font. Click one to dismiss it.
#
# Super+N dismisses all, Super+Ctrl+N brings back the last one, and
# Super+Shift+N toggles Do Not Disturb (shown in the bar's clock segment).
{ inputs, config, ... }:
let
  inherit (config.theme) font;
  c = config.theme.colors;
  # The scheme's own text colour (some palettes, like Everforest's, use a
  # dim grey for `on_surface`).
  text = config.theme.terminal.foreground;
in
{
  flake.modules.nixos.notifications =
    { config, ... }:
    {
      imports = [ inputs.wrappers.nixosModules.mako ];

      wrappers.mako = {
        enable = true;
        # D-Bus starts mako from its service file, which by default still
        # points at the unwrapped binary (without this config).
        filesToPatch = [
          "share/applications/*.desktop"
          "share/dbus-1/services/*.service"
        ];
        settings = {
          font = "${font.ui.family} ${toString font.ui.size}";
          background-color = c.surface;
          text-color = text;
          border-color = c.primary;
          progress-color = "over ${c.surface_container}";
          border-size = 2;
          border-radius = 0;
          padding = "8,12";
          margin = "8";
          width = 380;
          max-icon-size = 32;
          default-timeout = 6000;
          layer = "overlay";
          "urgency=low" = {
            border-color = c.outline_variant;
            text-color = c.on_surface_variant;
          };
          "urgency=critical" = {
            border-color = c.error;
            default-timeout = 0;
          };
          # Do Not Disturb: keep notifications (for `makoctl restore`) but
          # don't show them.
          "mode=do-not-disturb".invisible = 1;
        };
      };

      # Lets the session bus start mako when the first notification arrives.
      services.dbus.packages = [ config.wrappers.mako.wrapper ];
    };
}
