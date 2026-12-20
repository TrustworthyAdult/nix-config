# Ghostty with the theme's built-in Ghostty port and the monospace font.
{
  inputs,
  config,
  ...
}:
let
  inherit (config) theme;
in
{
  flake.modules.nixos.ghostty = {
    imports = [ inputs.wrappers.nixosModules.ghostty ];

    wrappers.ghostty = {
      enable = true;
      settings = {
        theme = theme.ghostty;
        font-family = theme.font.mono.family;
        font-size = theme.font.mono.size + 1;
        cursor-style = "block";
        cursor-style-blink = false;
        # No padding: the first row and column touch the window's edges.
        # The window is rarely a whole number of cells, so the leftover
        # sliver (at the bottom and right) takes the colour of the cells
        # next to it, and e.g. Neovim's last line reaches the bottom edge.
        window-padding-x = 0;
        window-padding-y = 0;
        window-padding-balance = false;
        window-padding-color = "extend";
      };
    };

    # Ghostty's shell integration tells it when the shell is idle at a
    # prompt, so closing an idle terminal doesn't ask for confirmation (it
    # only asks while something is running). Ghostty normally injects it by
    # overriding ZDOTDIR, but the zsh wrapper sets its own ZDOTDIR, so load
    # it the documented manual way instead, only inside Ghostty.
    wrappers.zsh.zshrc.content = ''
      if [[ -n $GHOSTTY_RESOURCES_DIR ]]; then
        source "$GHOSTTY_RESOURCES_DIR"/shell-integration/zsh/ghostty-integration
      fi
    '';
  };
}
