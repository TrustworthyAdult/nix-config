# Spotify, patched with spicetify to use its official Text theme. Spicetify
# has no Sonokai scheme, so it gets one through spicetify-nix's
# `customColorScheme`, with the theme's colours in the roles the Text
# theme's own schemes use.
{ inputs, config, ... }:
let
  c = config.theme.colors;
  hex = builtins.substring 1 6;
in
{
  flake.modules.nixos.spotify =
    { pkgs, ... }:
    let
      spicePkgs = inputs.spicetify-nix.legacyPackages.${pkgs.stdenv.hostPlatform.system};
    in
    {
      imports = [ inputs.spicetify-nix.nixosModules.spicetify ];

      programs.spicetify = {
        enable = true;
        theme = spicePkgs.themes.text;
        customColorScheme = builtins.mapAttrs (_: hex) {
          accent = c.primary;
          accent-active = c.primary;
          accent-inactive = c.surface_container;
          banner = c.primary;
          border-active = c.primary;
          border-inactive = c.outline_variant;
          header = c.on_surface_variant;
          highlight = c.outline_variant;
          main = c.surface;
          notification = c.secondary;
          notification-error = c.error;
          subtext = c.on_surface_variant;
          text = c.on_surface;
        };
      };
    };
}
