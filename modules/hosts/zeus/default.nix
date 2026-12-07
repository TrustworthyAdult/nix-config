{ inputs, config, ... }:
let
  inherit (config.flake.modules) nixos;
in
{
  flake.modules.nixos.zeus = {
    imports = [
      ./_hardware-configuration.nix

      nixos.boot
      nixos.nix
      nixos.locale
      nixos.console
      nixos.fonts
      nixos.networking
      nixos.bluetooth
      nixos.audio
      nixos.printing
      nixos.storage
      nixos.power

      nixos.hyprland
      nixos.noctalia
      nixos.bar
      nixos.notifications
      nixos.greeter
      nixos.toolkits

      nixos.zsh
      nixos.cli
      nixos.git
      nixos.gh
      nixos.rust

      nixos.firefox
      nixos.spotify
      nixos.ghostty
      nixos.neovim

      nixos.michael
    ];

    networking.hostName = "zeus";
    system.stateVersion = "26.05";
  };

  flake.nixosConfigurations.zeus = inputs.nixpkgs.lib.nixosSystem {
    modules = [ nixos.zeus ];
  };
}
