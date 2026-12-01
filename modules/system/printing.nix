{
  flake.modules.nixos.printing = {
    services.printing.enable = true;

    # Find network printers automatically.
    services.avahi = {
      enable = true;
      nssmdns4 = true;
      openFirewall = true;
    };
  };
}
