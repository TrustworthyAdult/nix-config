# The look, in one place: Everforest (dark, medium), square corners, and
# JetBrains Mono (its Nerd Font build) for the things this config styles: the
# terminal, Neovim, Waybar, mako and Noctalia. General apps keep their own
# fonts (see system/fonts.nix).
#
# Every app uses an existing Everforest port: nvf's built-in everforest theme,
# Ghostty's built-in "Everforest Dark Med", and Noctalia's community
# "Everforest" palette, which Noctalia's templates carry on to GTK and Qt.
#
# Things without a port (the greeter, Hyprland's borders, Waybar, mako,
# starship and the console) take their colours from a pinned copy of that
# same Noctalia palette, _palettes/everforest.json, fetched unchanged from
# its community catalogue (api.noctalia.dev/palette/Everforest?version=2).
# Nothing is hand-picked.
{ lib, ... }:
let
  inherit (lib) mkOption types;

  palette = (lib.importJSON ./_palettes/everforest.json).dark;
  terminal = palette.terminal;
in
{
  options.theme = {
    name = mkOption {
      type = types.str;
      description = "Display name of the colour scheme.";
    };
    colors = mkOption {
      type = types.attrsOf types.str;
      description = ''
        The scheme's colour roles (Noctalia's names: primary, surface,
        on_surface, outline_variant, ...) as #rrggbb hex strings.
      '';
    };
    terminal = mkOption {
      type = types.attrsOf types.anything;
      description = "The scheme's terminal colours, as in Noctalia's palette format.";
    };
    ansi = mkOption {
      type = types.listOf types.str;
      description = "The scheme's 16 terminal colours, 0-15.";
    };
    wallpaper = mkOption {
      type = types.path;
      description = ''
        Desktop wallpaper. A path in this repo: Nix copies it into the store
        on rebuild, so it travels with the config. (It must be tracked by
        git, or the flake can't see it.)
      '';
    };
    cursor = {
      name = mkOption {
        type = types.str;
        description = "Cursor theme name.";
      };
      package = mkOption {
        type = types.functionTo types.package;
        description = "Function from pkgs to the package providing the cursor theme.";
      };
      size = mkOption {
        type = types.int;
        description = "Cursor size.";
      };
    };
    icons = {
      name = mkOption {
        type = types.str;
        description = "Icon theme name.";
      };
      package = mkOption {
        type = types.functionTo types.package;
        description = "Function from pkgs to the package providing the icon theme.";
      };
    };
    ghostty = mkOption {
      type = types.str;
      description = "Name of the matching built-in Ghostty theme.";
    };
    noctalia = {
      source = mkOption {
        type = types.enum [
          "builtin"
          "community"
        ];
        description = "Where Noctalia gets the palette: built in, or its community catalogue.";
      };
      name = mkOption {
        type = types.str;
        description = "Name of the matching Noctalia palette.";
      };
    };
    nvim = {
      name = mkOption {
        type = types.str;
        description = "nvf built-in theme name.";
      };
      style = mkOption {
        type = types.str;
        description = "Style (variant) of the nvf theme.";
      };
      lualine = mkOption {
        type = types.str;
        description = "Name of the matching lualine theme.";
      };
      statusline = mkOption {
        type = types.attrsOf (
          types.submodule {
            options = {
              fg = mkOption { type = types.str; };
              bg = mkOption { type = types.str; };
              bold = mkOption {
                type = types.bool;
                default = false;
              };
            };
          }
        );
        description = ''
          Neovim's status line (lualine) in normal mode, per section: `edge`
          (the left edge bar), `a` (the mode), `b` and `c`, each with `fg`,
          `bg` and whether its text is `bold`. The bar reuses them to match it.
        '';
      };
    };
    font =
      let
        fontOptions = what: {
          family = mkOption {
            type = types.str;
            description = "Font family for ${what}.";
          };
          package = mkOption {
            type = types.functionTo types.package;
            description = "Function from pkgs to the package providing the font.";
          };
          size = mkOption {
            type = types.int;
            description = "Base font size in points.";
          };
        };
      in
      {
        ui = fontOptions "the shell, GTK and Qt apps";
        mono = fontOptions "the terminal and editor (monospace)";
      };
  };

  config.theme = {
    name = "Everforest";
    wallpaper = ./_wallpapers/everforest-mojave.png;
    cursor = {
      name = "everforest-cursors";
      package = pkgs: pkgs.everforest-cursors;
      size = 24;
    };
    icons = {
      name = "Everforest-Dark";
      package = pkgs: pkgs.everforest-gtk-theme;
    };
    ghostty = "Everforest Dark Med";
    noctalia = {
      source = "community";
      name = "Everforest";
    };
    nvim = {
      name = "everforest";
      style = "medium";
      lualine = "everforest";
      # As rendered by everforest's lualine theme (normal mode, dark medium):
      # a is bg0 on statusline1 (green), bold; b grey2 on bg3; c grey1 on bg1.
      # bg1 (#343f44) isn't in the Noctalia palette; the rest are.
      statusline =
        let
          green = palette.primary; # statusline1
          bg0 = palette.surface_container;
          bg3 = palette.shadow;
          grey2 = palette.tertiary;
        in
        {
          edge = {
            fg = green;
            bg = bg3;
          };
          a = {
            fg = bg0;
            bg = green;
            bold = true;
          };
          b = {
            fg = grey2;
            bg = bg3;
          };
          c = {
            fg = palette.on_surface; # grey1
            bg = "#343f44";
          };
        };
    };

    colors = removeAttrs palette [ "terminal" ];
    inherit terminal;
    ansi =
      let
        order = [
          "black"
          "red"
          "green"
          "yellow"
          "blue"
          "magenta"
          "cyan"
          "white"
        ];
      in
      map (n: terminal.normal.${n}) order ++ map (n: terminal.bright.${n}) order;

    # JetBrains Mono with Nerd Font icons: `mono` for the terminal, `ui`
    # (a point smaller) for Noctalia, Waybar and mako.
    font = rec {
      mono = {
        family = "JetBrainsMono Nerd Font";
        package = pkgs: pkgs.nerd-fonts.jetbrains-mono;
        size = 11;
      };
      ui = mono // {
        size = 10;
      };
    };
  };
}
