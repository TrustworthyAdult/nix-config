# Terminal tools, each in Everforest: btop with its built-in
# everforest-dark-medium theme, bat in the terminal's own colours (its `ansi`
# theme; bat has no Everforest theme), eza (also in the terminal's colours, with
# icons) behind `ls`, and fastfetch (with its NixOS logo) to run when you
# want it.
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
        color_theme = "everforest-dark-medium";
        # Use the terminal's (see-through) background.
        theme_background = false;
      };
    };

    wrappers.bat = {
      enable = true;
      settings.theme = "ansi";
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
