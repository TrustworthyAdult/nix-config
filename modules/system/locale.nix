{ lib, config, ... }:
{
  # Shared with the compositor (Hyprland) and the greeter, which don't
  # read the console keymap.
  options.keyboard.layout = lib.mkOption {
    type = lib.types.str;
    description = "XKB keyboard layout.";
  };
  config.keyboard.layout = "gb";

  config.flake.modules.nixos.locale = {
    time.timeZone = "Europe/London";

    i18n.defaultLocale = "en_GB.UTF-8";

    i18n.extraLocaleSettings = {
      LC_ADDRESS = "en_GB.UTF-8";
      LC_IDENTIFICATION = "en_GB.UTF-8";
      LC_MEASUREMENT = "en_GB.UTF-8";
      LC_MONETARY = "en_GB.UTF-8";
      LC_NAME = "en_GB.UTF-8";
      LC_NUMERIC = "en_GB.UTF-8";
      LC_PAPER = "en_GB.UTF-8";
      LC_TELEPHONE = "en_GB.UTF-8";
      LC_TIME = "en_GB.UTF-8";
    };

    console.keyMap = "uk";
  };
}
