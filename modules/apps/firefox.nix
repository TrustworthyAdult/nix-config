# Firefox, themed from the desktop palette: Noctalia's `pywalfox` template
# (desktop/noctalia.nix) writes the colours and acts as the Pywalfox
# extension's native host; the extension, installed here by policy, applies
# them. After the first login, restart Firefox once so it finds the host.
{
  flake.modules.nixos.firefox = {
    programs.firefox = {
      enable = true;
      policies.ExtensionSettings."pywalfox@frewacom.org" = {
        installation_mode = "force_installed";
        install_url = "https://addons.mozilla.org/firefox/downloads/latest/pywalfox/latest.xpi";
      };
    };
  };
}
