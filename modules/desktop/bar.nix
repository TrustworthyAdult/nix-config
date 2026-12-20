# Waybar as a powerline, in the style of Neovim's status line (lualine) but
# in the theme's own colours, with the theme font:
#
#   [  ]◤[ 1 2 3 ]◤ window title     tray ◥[ vol │ … │ battery ]◥[ clock │ ⏻ ]
#
# The NixOS logo sits where lualine shows the mode and opens the launcher.
# The outer segments are the palette's accents (primary on the left,
# tertiary on the right), the inner ones a raised surface with each icon in
# its own terminal colour, and the bar itself a shade above the windows.
# Like lualine, segments end in a "/" slant on the left and start with a
# "\" slant on the right, and modules within a segment are divided by thin
# slants.
#
# Clicking a segment opens the matching tab of Noctalia's control centre
# (desktop/noctalia.nix), which has no bar of its own.
#
# A separator takes its colours from the segments either side of it, so a
# segment must never vanish, and a divider must never be left next to an
# empty module. Modules that hide themselves (`hideable`) share a segment
# with one that is always shown and get no dividers; the tray and window
# title sit on the bar's own colour, outside the segments.
{ inputs, config, ... }:
let
  inherit (config.theme) font;
  c = config.theme.colors;
  # The scheme's own text colour (some palettes, like Everforest's, use a
  # dim grey for `on_surface`).
  text = config.theme.terminal.foreground;
  ansi = config.theme.terminal.normal;

  # Segment colours. The bar sits on `surface_container`, a shade above the
  # windows (`surface`); inner segments are raised a step further.
  bar = c.surface_container;
  accent = bg: fg: {
    inherit bg fg;
    bold = true;
  };
  inner = {
    bg = c.outline_variant;
    fg = text;
    bold = false;
  };

  # A Nerd Font glyph from its hex code point (Nix strings have no \u).
  glyph = code: builtins.fromJSON ''"\u${code}"'';
  # An icon in its own colour, through Waybar's Pango markup.
  icon = color: s: "<span color='${color}'>${s}</span>";

  noctalia = args: "noctalia msg ${args}";
  controlCentre = tab: noctalia "panel-toggle control-center ${tab}";

  left = [
    {
      modules = [ "custom/nixos" ];
      style = accent c.primary c.on_primary;
    }
    {
      modules = [ "niri/workspaces" ];
      style = inner;
    }
  ];

  right = [
    {
      modules = [
        "pulseaudio"
        "backlight"
        "network"
        "bluetooth"
        "battery"
      ];
      style = inner;
    }
    {
      modules = [
        "custom/dnd"
        "clock"
        "custom/power"
      ];
      style = accent c.tertiary c.on_tertiary;
    }
  ];

  hideable = [ "custom/dnd" ];

  # Icon colours in the inner segment, from the terminal palette (in
  # Sonokai, "cyan" is its orange).
  moduleSettings = makoctl: {
    "custom/nixos" = {
      # nf-linux-nixos. The icon is drawn wider than its cell, so spaces
      # either side give it room.
      format = " ${glyph "f313"} ";
      tooltip = false;
      on-click = noctalia "panel-toggle launcher";
    };
    "niri/workspaces" = {
      format = "{index}";
      on-scroll-up = "niri msg action focus-workspace-up";
      on-scroll-down = "niri msg action focus-workspace-down";
    };
    "niri/window" = {
      format = "{title}";
      max-length = 80;
      separate-outputs = true;
    };
    tray = {
      icon-size = 14;
      spacing = 8;
    };
    pulseaudio = {
      format = "${icon ansi.yellow "󰕾"} {volume}%";
      format-muted = "${icon c.on_surface_variant "󰝟"} mute";
      on-click = controlCentre "audio";
      on-click-right = noctalia "volume-mute";
    };
    backlight = {
      format = "${icon ansi.cyan "󰃠"} {percent}%";
      on-click = controlCentre "monitor";
    };
    network = {
      format-wifi = "${icon ansi.blue "󰖩"} {essid}";
      format-ethernet = "${icon ansi.blue "󰈀"} wired";
      format-disconnected = "${icon c.error "󰖪"} offline";
      tooltip-format = "{ifname} {ipaddr}";
      on-click = controlCentre "network";
    };
    bluetooth = {
      format = "${icon ansi.blue "󰂯"}";
      format-off = "${icon c.on_surface_variant "󰂲"}";
      format-connected = "${icon ansi.blue "󰂱"} {num_connections}";
      on-click = controlCentre "bluetooth";
    };
    battery = {
      format = "${icon ansi.green "{icon}"} {capacity}%";
      format-charging = "${icon ansi.green "󰂄"} {capacity}%";
      format-icons = [
        "󰁺"
        "󰁼"
        "󰁾"
        "󰂀"
        "󰁹"
      ];
      states = {
        warning = 25;
        critical = 10;
      };
      on-click = controlCentre "power";
    };
    # Shown only while mako is in Do Not Disturb mode. Toggling it (here or
    # with Super+Shift+N) signals Waybar to refresh it.
    "custom/dnd" = {
      exec = "${makoctl} mode | grep -q do-not-disturb && echo '󰂛' || true";
      signal = 8;
      interval = "once";
      tooltip = false;
      on-click = "${makoctl} mode -t do-not-disturb; pkill -RTMIN+8 waybar";
    };
    clock = {
      format = "{:%a %d %b  %H:%M}";
      tooltip = false;
      on-click = controlCentre "calendar";
    };
    "custom/power" = {
      format = "⏻";
      tooltip = false;
      on-click = noctalia "panel-toggle session";
    };
  };

  # Waybar's CSS id for a module: "niri/window" → "window",
  # "custom/x" → "custom-x".
  cssId =
    module:
    let
      parts = builtins.split "/" module;
      name = builtins.elemAt parts (builtins.length parts - 1);
    in
    if builtins.head parts == "custom" then "custom-${name}" else name;

  imap0 = f: list: builtins.genList (i: f i (builtins.elemAt list i)) (builtins.length list);
  concatImap = f: list: builtins.concatLists (imap0 f list);
  elem = x: list: builtins.any (y: y == x) list;

  # Segment colours, or the bar itself beyond either end.
  bgAt =
    segments: i:
    if i >= 0 && i < builtins.length segments then (builtins.elemAt segments i).style.bg else bar;

  # Section separators: left segments end in a slant into the next one,
  # right segments start with a slant out of the previous one.
  leftSep = i: "custom/sl${toString i}";
  rightSep = i: "custom/sr${toString i}";

  # Thin dividers between a segment's modules, as lualine's component
  # separators; none next to a module that can hide itself.
  divider =
    side: i: k:
    "custom/d${side}${toString i}_${toString k}";
  withDividers =
    side: i: modules:
    concatImap (
      k: m:
      let
        prev = builtins.elemAt modules (k - 1);
      in
      if k > 0 && !(elem m hideable) && !(elem prev hideable) then
        [
          (divider side i k)
          m
        ]
      else
        [ m ]
    ) modules;

  leftModules = i: s: withDividers "l" i s.modules;
  rightModules = i: s: withDividers "r" i s.modules;

  isDivider = m: builtins.match "custom/d[lr].*" m != null;

  separatorSettings = name: code: {
    inherit name;
    value = {
      format = glyph code;
      tooltip = false;
    };
  };

  separators =
    imap0 (i: _: separatorSettings (leftSep i) "e0bc") left
    ++ imap0 (i: _: separatorSettings (rightSep i) "e0be") right;

  dividers =
    concatImap (
      i: s: map (d: separatorSettings d "e0b1") (builtins.filter isDivider (leftModules i s))
    ) left
    ++ concatImap (
      i: s: map (d: separatorSettings d "e0b3") (builtins.filter isDivider (rightModules i s))
    ) right;

  segmentCss =
    sep: neighbour: modulesOf: segments:
    builtins.concatStringsSep "\n" (
      imap0 (i: s: ''
        ${builtins.concatStringsSep ", " (map (m: "#${cssId m}") (modulesOf i s))} {
          background: ${s.style.bg};
          color: ${s.style.fg};
          font-weight: ${if s.style.bold then "bold" else "normal"};
        }
        #${cssId (sep i)} {
          color: ${s.style.bg};
          background: ${bgAt segments (neighbour i)};
        }
      '') segments
    );

  # The bar is as tall as a line of text (`textSize`). A powerline glyph is
  # drawn from the font's ascent to descent, which lands a pixel short of the
  # line GTK lays out, so the separators use a slightly larger size and a
  # negative vertical margin: the bigger glyph overhangs the bar a little at
  # top and bottom, where it is cut off, without making the bar taller.
  textSize = 15;
  separatorSize = 17;
  separatorOverhang = 2;

  fullHeight = map (s: "#${cssId s.name}") separators;

  style = ''
    /* Waybar is a GTK3 app and inherits the GTK theme's margins, padding,
       rounding and button styling; reset all of it. */
    * {
      font-family: "${font.ui.family}";
      font-size: ${toString textSize}px;
      border: none;
      border-radius: 0;
      margin: 0;
      padding: 0;
      min-height: 0;
      min-width: 0;
      box-shadow: none;
      text-shadow: none;
      background-image: none;
    }

    window#waybar {
      background: ${bar};
      color: ${text};
    }

    /* Text modules get side padding; the workspace list pads its buttons. */
    .modules-left > widget > label,
    .modules-right > widget > label,
    #tray {
      padding: 0 8px;
    }

    /* The power glyph is drawn wider than its cell; give it room before
       the screen edge. */
    #custom-power {
      padding: 0 16px 0 8px;
    }

    #custom-nixos {
      padding: 0 4px;
    }

    /* Other workspaces are grey; the active one is bold in the logo's
       accent. */
    #workspaces button {
      padding: 0 8px;
      color: ${c.on_surface_variant};
      background: transparent;
    }
    #workspaces button:hover {
      color: ${c.on_hover};
      background: ${c.hover};
    }
    #workspaces button.active {
      color: ${c.primary};
      font-weight: bold;
    }
    #workspaces button.urgent {
      color: ${c.on_error};
      background: ${c.error};
    }

    /* Section separators and dividers sit flush against their
       neighbours. */
    ${builtins.concatStringsSep ",\n" (fullHeight ++ map (d: "#${cssId d.name}") dividers)} {
      padding: 0;
    }

    /* Full-height glyphs overhang the bar slightly so they always reach its
       top and bottom edges. */
    ${builtins.concatStringsSep ",\n" fullHeight} {
      font-size: ${toString separatorSize}px;
      margin: -${toString separatorOverhang}px 0;
    }

    #battery.warning { color: ${c.error}; }
    #battery.critical { color: ${c.error}; font-weight: bold; }
    #pulseaudio.muted { color: ${c.on_surface_variant}; }

    tooltip {
      background: ${c.surface};
      border: 1px solid ${c.primary};
    }
    tooltip label {
      color: ${text};
    }

    ${segmentCss leftSep (i: i + 1) leftModules left}
    ${segmentCss rightSep (i: i - 1) rightModules right}
  '';
in
{
  flake.modules.nixos.bar =
    { pkgs, lib, ... }:
    {
      imports = [ inputs.wrappers.nixosModules.waybar ];

      wrappers.waybar = {
        enable = true;
        settings = {
          layer = "top";
          position = "top";
          spacing = 0;
          modules-left = concatImap (i: s: leftModules i s ++ [ (leftSep i) ]) left ++ [ "niri/window" ];
          modules-center = [ ];
          modules-right = [ "tray" ] ++ concatImap (i: s: [ (rightSep i) ] ++ rightModules i s) right;
        }
        // moduleSettings (lib.getExe' pkgs.mako "makoctl")
        // builtins.listToAttrs (separators ++ dividers);
        # Passed as a path: the wrapper's own content option builds the
        # stylesheet from the wrong field.
        "style.css".path = pkgs.writeText "waybar-style.css" style;
      };
    };
}
