# The look, in one place: Catppuccin Mocha, square corners, and JetBrains Mono
# (its Nerd Font build) for the things this config styles itself: the
# terminal, Neovim, Waybar, mako and Noctalia. General apps keep their own
# fonts (see system/fonts.nix).
#
# Every app uses an existing Catppuccin port: nvf's built-in catppuccin theme,
# Ghostty's built-in "Catppuccin Mocha", and Noctalia's built-in "Catppuccin"
# palette, which Noctalia's templates carry on to GTK and Qt.
#
# Things without a port (the greeter, Hyprland's borders, Waybar, mako,
# starship and the console) take their colours from a pinned copy of that
# same Noctalia palette, _palettes/catppuccin.json, extracted mechanically from
# Noctalia's source (src/theme/builtin_palettes.cpp, v5.6.0) into its palette
# file format. Nothing is hand-picked.
{ lib, ... }:
let
  inherit (lib) mkOption types;

  palette = (lib.importJSON ./_palettes/catppuccin.json).dark;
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
    name = "Catppuccin Mocha";
    wallpaper = ./_wallpapers/nix-magenta-blue-1920x1080.png;
    cursor = {
      name = "catppuccin-mocha-dark-cursors";
      package = pkgs: pkgs.catppuccin-cursors.mochaDark;
      size = 24;
    };
    icons = {
      # Papirus with Catppuccin's Mocha folder colours (blue accent).
      name = "Papirus-Dark";
      package = pkgs: pkgs.catppuccin-papirus-folders;
    };
    ghostty = "Catppuccin Mocha";
    noctalia = {
      source = "builtin";
      name = "Catppuccin";
    };
    nvim = {
      name = "catppuccin";
      style = "mocha";
      lualine = "catppuccin-mocha";
      # As rendered by catppuccin.nvim's lualine theme (normal mode): a is
      # blue on mantle, b blue on surface0, c text on mantle. `#181825` is
      # Mocha's mantle, which isn't in the Noctalia palette. (In Neovim c is
      # see-through; the bar uses mantle as its background instead.)
      statusline =
        let
          blue = terminal.normal.blue;
          surface0 = palette.surface_container;
          mantle = "#181825";
        in
        {
          edge = {
            fg = blue;
            bg = surface0;
          };
          a = {
            fg = mantle;
            bg = blue;
            bold = true;
          };
          b = {
            fg = blue;
            bg = surface0;
          };
          c = {
            fg = palette.on_surface;
            bg = mantle;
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
