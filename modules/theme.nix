# The look, in one place: Sonokai (its default style), square corners, no
# transparency, and JetBrains Mono (its Nerd Font build) for the things this
# config styles: the terminal, Neovim, Waybar, mako and Noctalia. General
# apps keep their own fonts (see system/fonts.nix).
#
# Ports used where they exist: Sonokai's own Neovim colorscheme and lualine
# theme, and Ghostty's built-in "Sonokai". btop and bat use the terminal's
# colours. Sonokai has no icons or cursors; Papirus and Bibata are neutral.
#
# Noctalia has no Sonokai palette (built in or community), so
# _palettes/sonokai.json is one in Noctalia's format, mapped from Sonokai's
# own default-style palette (sainnhe/sonokai, autoload/sonokai.vim) and the
# terminal colours of Ghostty's Sonokai port. Noctalia's templates carry it
# on to GTK, Qt and Firefox; the greeter, niri, Waybar, mako, Spotify,
# starship and the console take their colours from it too.
{ lib, ... }:
let
  inherit (lib) mkOption types;

  paletteFile = lib.importJSON ./_palettes/sonokai.json;
  palette = paletteFile.dark;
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
      type = types.nullOr types.path;
      default = null;
      description = ''
        Desktop wallpaper, or null for a plain `background` colour. A path in
        this repo: Nix copies it into the store on rebuild, so it travels
        with the config. (It must be tracked by git, or the flake can't see
        it.)
      '';
    };
    background = mkOption {
      type = types.str;
      description = ''
        Solid desktop colour: shown when there's no wallpaper, and behind
        the workspaces in niri's overview.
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
          "custom"
        ];
        description = ''
          Where Noctalia gets the palette: built in, its community catalogue,
          or (for a scheme it has neither for) `custom`, the palette file
          this theme's colours come from.
        '';
      };
      name = mkOption {
        type = types.nullOr types.str;
        default = null;
        description = "Name of the matching Noctalia palette (unused for `custom`).";
      };
      palette = mkOption {
        type = types.attrsOf types.anything;
        default = { };
        description = "The whole palette file, for `custom`.";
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
      plugin = mkOption {
        type = types.nullOr (types.functionTo types.package);
        default = null;
        description = ''
          For a scheme nvf has no built-in theme for: a function from pkgs to
          the colorscheme plugin, used instead of nvf's theme support (and
          `name` and `style` are then unused). `setup` applies it.
        '';
      };
      setup = mkOption {
        type = types.lines;
        default = "";
        description = ''
          Lua that sets up and applies `plugin`'s colorscheme. It runs where
          nvf runs its own themes: before any other plugin is set up.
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
    name = "Sonokai";
    # No wallpaper: a plain desktop in Sonokai's bg0, a step darker than
    # the bar (bg1).
    wallpaper = null;
    background = palette.surface;
    # Sonokai has no cursors or icons of its own; these are neutral dark ones.
    cursor = {
      name = "Bibata-Modern-Classic";
      package = pkgs: pkgs.bibata-cursors;
      size = 24;
    };
    icons = {
      name = "Papirus-Dark";
      package = pkgs: pkgs.papirus-icon-theme;
    };
    ghostty = "Sonokai";
    noctalia = {
      source = "custom";
      palette = paletteFile;
    };
    nvim = {
      # Not one of nvf's built-in themes, so Sonokai's own plugin.
      name = "sonokai";
      style = "default";
      lualine = "sonokai";
      plugin = pkgs: pkgs.vimPlugins.sonokai;
      setup = ''
        vim.g.sonokai_style = "default"
        vim.cmd.colorscheme("sonokai")
      '';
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
