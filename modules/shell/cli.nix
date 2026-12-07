# Terminal tools, each in Catppuccin Mocha: btop with Catppuccin's official
# theme (via nixpkgs' `catppuccin` package), bat with its built-in one, eza
# (in the terminal's colours, with icons) behind `ls`, and fastfetch (with
# its NixOS logo) to run when you want it.
{ inputs, ... }:
{
  flake.modules.nixos.cli =
    { pkgs, ... }:
    let
      catppuccin = pkgs.catppuccin.override {
        variant = "mocha";
        themeList = [ "btop" ];
      };
    in
    {
      imports = [
        inputs.wrappers.nixosModules.btop
        inputs.wrappers.nixosModules.bat
        inputs.wrappers.nixosModules.eza
        inputs.wrappers.nixosModules.fastfetch
      ];

      wrappers.btop = {
        enable = true;
        settings = {
          color_theme = "${catppuccin}/btop/catppuccin_mocha.theme";
          # Use the terminal's (see-through) background.
          theme_background = false;
        };
      };

      wrappers.bat = {
        enable = true;
        settings.theme = "Catppuccin Mocha";
      };

      wrappers.eza.enable = true;

      wrappers.fastfetch.enable = true;

      wrappers.zsh = {
        zshAliases = {
          ls = "eza --icons --group-directories-first";
          ll = "eza --icons --group-directories-first --long --git";
          la = "eza --icons --group-directories-first --long --git --all";
          tree = "eza --icons --tree";
        };
      };
    };
}
