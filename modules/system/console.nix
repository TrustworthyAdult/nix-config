# The text console (TTYs) in the theme's terminal colours, with a bold
# bitmap font since the console can't render the theme font.
{ config, ... }:
let
  inherit (config.theme) ansi;
in
{
  flake.modules.nixos.console =
    { pkgs, lib, ... }:
    {
      console = {
        earlySetup = true;
        colors = map (lib.removePrefix "#") ansi;
        packages = [ pkgs.terminus_font ];
        font = "ter-v22b";
      };
    };
}
