# systemd-boot, then a quiet boot: Plymouth's NixOS BGRT theme (the
# firmware's logo with a spinning NixOS snowflake below it) instead of
# scrolling kernel and service messages, up to the login screen.
{
  flake.modules.nixos.boot =
    { pkgs, ... }:
    {
      boot.loader.systemd-boot.enable = true;
      boot.loader.efi.canTouchEfiVariables = true;

      boot.plymouth = {
        enable = true;
        theme = "nixos-bgrt";
        themePackages = [ pkgs.nixos-bgrt-plymouth ];
      };

      # Keep the console quiet so the splash isn't interrupted. Errors still
      # show, and `journalctl -b` has everything.
      boot.consoleLogLevel = 3;
      boot.kernelParams = [
        "quiet"
        "splash"
        "udev.log_level=3"
        "rd.udev.log_level=3"
        "systemd.show_status=auto"
      ];
    };
}
