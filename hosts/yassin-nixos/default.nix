{ hostname, ... }:

{
  imports = [
    ./hardware-configuration.nix
    ./disks.nix
    ../../modules/nixos
    ../../modules/nixos/desktop/keyboard.nix
    ../../modules/nixos/desktop/plasma.nix
    ../../modules/nixos/gaming/eac.nix
    ../../modules/nixos/gaming/steam.nix
    ../../modules/nixos/printing.nix
    ../../modules/nixos/tailscale.nix
  ];

  networking.hostName = hostname;
  system.stateVersion = "26.11";

  # T3 fleet: declarative server + Tailnet HTTPS on the default port.
  # Tailscale-only: loopback bind + `tailscale serve` HTTPS. No raw
  # LAN/tailnet :3773.
  services.t3code = {
    enable = true;
    lan = false;
    host = "127.0.0.1";
    tailscaleHttpsPort = 443;
  };
}
