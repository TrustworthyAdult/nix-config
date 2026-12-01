# Spotify, patched with spicetify to use its official Gruvbox theme
# (Onepunch, dark scheme).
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
        theme = spicePkgs.themes.onepunch;
        colorScheme = "dark";
      };
    };
}
