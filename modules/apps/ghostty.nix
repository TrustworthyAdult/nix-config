# Ghostty with the theme's built-in Ghostty port and the monospace font.
{ inputs, config, ... }:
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
        window-padding-x = 8;
        window-padding-y = 6;
        # Only the background is see-through, so text stays crisp. Hyprland
        # exempts Ghostty from its whole-window opacity and blurs behind it.
        background-opacity = 0.9;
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
