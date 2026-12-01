# GTK and Qt apps. Colours come from Noctalia's gtk3/gtk4/qt templates
# (desktop/noctalia.nix); this sets up what those templates build on:
# adw-gtk3 so GTK3 apps follow libadwaita's colours, square corners, the
# theme's cursor and icons, and qt5ct/qt6ct pointed at the colour scheme file
# Noctalia writes. Fonts are left to each app (see system/fonts.nix).
#
# The icon theme set here is also what Noctalia's launcher and tray use; it
# reads the same GNOME interface setting.
{ config, ... }:
let
  inherit (config.theme) cursor icons;

  # GTK reads one user stylesheet, gtk.css, which Noctalia also manages: it
  # adds `@import url("noctalia.css")` unless an import of it is already
  # there. Writing gtk.css as two imports, square corners and Noctalia's
  # colours, keeps both, and Noctalia leaves the file alone. User
  # stylesheets outrank the theme, so a plain rule beats libadwaita's.
  gtkCss = v: [
    "L+ %h/.config/gtk-${v}.0/square.css - - - - ${./_square.css}"
    ''f+ %h/.config/gtk-${v}.0/gtk.css - - - - @import url("square.css");\n@import url("noctalia.css");\n''
  ];

  # qt5ct/qt6ct config, rewritten at each login so it follows this file.
  qtct =
    v:
    "f+ %h/.config/qt${v}ct/qt${v}ct.conf - - - - "
    + "[Appearance]\\n"
    + "style=Fusion\\n"
    + "custom_palette=true\\n"
    + "color_scheme_path=%h/.config/qt${v}ct/colors/noctalia.conf\\n"
    + "icon_theme=${icons.name}\\n";
in
{
  flake.modules.nixos.toolkits =
    { pkgs, ... }:
    {
      environment.systemPackages = [
        pkgs.adw-gtk3
        (cursor.package pkgs)
        (icons.package pkgs)
      ];

      # For apps that read the cursor from the environment rather than GTK.
      environment.sessionVariables = {
        XCURSOR_THEME = cursor.name;
        XCURSOR_SIZE = toString cursor.size;
      };

      programs.dconf = {
        enable = true;
        profiles.user.databases = [
          {
            settings."org/gnome/desktop/interface" = {
              color-scheme = "prefer-dark";
              gtk-theme = "adw-gtk3-dark";
              icon-theme = icons.name;
              cursor-theme = cursor.name;
              cursor-size = pkgs.lib.gvariant.mkInt32 cursor.size;
            };
          }
        ];
      };

      qt = {
        enable = true;
        platformTheme = "qt5ct";
      };

      systemd.user.tmpfiles.rules = [
        (qtct "5")
        (qtct "6")
      ]
      ++ gtkCss "3"
      ++ gtkCss "4";
    };
}
