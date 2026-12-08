# The text console (TTYs) in the theme's terminal colours, with a bold
# bitmap font since the console can't render the theme font.
#
# The console has no separate background and text colours: it uses colour 0
# (black) as the background and colour 7 (white) as default text. So those
# two are the palette's surface (as behind Ly and Ghostty) and the scheme's
# text colour; otherwise a scheme whose black is a mid grey (like
# Everforest's) gives a light grey console.
{ config, ... }:
let
  inherit (config.theme) ansi terminal;
  c = config.theme.colors;
in
{
  flake.modules.nixos.console =
    { pkgs, lib, ... }:
    let
      colors =
        [ c.surface ]
        ++ lib.sublist 1 6 ansi
        ++ [ terminal.foreground ]
        ++ lib.sublist 8 8 ansi;
    in
    {
      console = {
        earlySetup = true;
        colors = map (lib.removePrefix "#") colors;
        packages = [ pkgs.terminus_font ];
        font = "ter-v22b";
      };
    };
}
