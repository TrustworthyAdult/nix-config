# Spotify, patched with spicetify to use its official Text theme in the
# Everforest (dark, medium) colour scheme.
{ inputs, ... }:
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
        colorScheme = "EverforestDarkMedium";
      };
    };
}
