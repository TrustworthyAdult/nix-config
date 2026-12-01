# Terminal tools, each in Gruvbox: btop and bat with their own built-in
# Gruvbox Dark themes, eza (in the terminal's colours, with icons) behind
# `ls`, and fastfetch (with its NixOS logo) to run when you want it.
{ inputs, ... }:
{
  flake.modules.nixos.cli = {
    imports = [
      inputs.wrappers.nixosModules.btop
      inputs.wrappers.nixosModules.bat
      inputs.wrappers.nixosModules.eza
      inputs.wrappers.nixosModules.fastfetch
    ];

    wrappers.btop = {
      enable = true;
      settings = {
        color_theme = "gruvbox_dark";
        # Use the terminal's (see-through) background.
        theme_background = false;
      };
    };

    wrappers.bat = {
      enable = true;
      settings.theme = "gruvbox-dark";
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
