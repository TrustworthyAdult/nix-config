# Battery status and power profiles (balanced / performance / power saver).
{
  flake.modules.nixos.power = {
    services.upower.enable = true;
    services.power-profiles-daemon.enable = true;
  };
}
