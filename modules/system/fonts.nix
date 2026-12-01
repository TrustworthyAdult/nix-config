# Fonts to install. No system-wide font preferences: general apps (Firefox,
# Spotify, GTK and Qt apps) keep their own and NixOS's defaults. The theme
# font is only used where a config names it explicitly: Ghostty, Waybar,
# mako and Noctalia.
{ config, ... }:
let
  inherit (config.theme) font;
in
{
  flake.modules.nixos.fonts =
    { pkgs, ... }:
    {
      fonts = {
        # DejaVu, Liberation and friends: the defaults general apps fall
        # back to.
        enableDefaultPackages = true;
        packages = [
          (font.mono.package pkgs)
          pkgs.noto-fonts
          pkgs.noto-fonts-color-emoji
        ];
      };
    };
}
