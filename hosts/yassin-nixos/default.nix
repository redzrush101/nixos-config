{ hostname, ... }:

{
  imports = [
    ./hardware-configuration.nix
    ./disks.nix
    ../../modules/nixos
    ../../modules/nixos/desktop/keyboard.nix
    ../../modules/nixos/desktop/plasma.nix
    ../../modules/nixos/gaming/eac.nix
    ../../modules/nixos/printing.nix
    ../../modules/nixos/ssh.nix
    ../../modules/nixos/tailscale.nix
  ];

  networking.hostName = hostname;
  system.stateVersion = "26.11";
}
