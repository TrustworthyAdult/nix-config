# Login screen: Ly, a text-mode login box on the console. It lists niri
# as a session and logs in with the console keymap (system/locale.nix).
#
# Ly has no theme presets, so its colours are the theme's palette roles,
# given as exact colours (full_color): the palette's surface as background,
# the scheme's text colour, its primary accent for the box border, and its error
# colour (bold) for failed logins. Being a console program it draws with the
# console's bitmap font (system/console.nix), not the desktop font.
{ config, ... }:
let
  c = config.theme.colors;
  # The scheme's own text colour (some palettes, like Everforest's, use a
  # dim grey for `on_surface`).
  text = config.theme.terminal.foreground;

  # Ly's colour format: 0xSSRRGGBB, where SS holds style bits (0x01 = bold).
  color = style: hex: "0x${style}${builtins.substring 1 6 hex}";
in
{
  flake.modules.nixos.greeter = {
    services.displayManager.ly = {
      enable = true;
      x11Support = false;
      settings = {
        full_color = true;
        bg = color "00" c.surface;
        fg = color "00" text;
        border_fg = color "00" c.primary;
        error_bg = color "00" c.surface;
        error_fg = color "01" c.error;
        animation = "none";
        clock = "%a %d %b  %H:%M";
        asterisk = "*";
        numlock = true;
      };
    };
  };
}
