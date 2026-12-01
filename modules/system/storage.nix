# Mounting USB drives and phones, and trash/network locations in file pickers.
{
  flake.modules.nixos.storage = {
    services.udisks2.enable = true;
    services.gvfs.enable = true;
  };
}
