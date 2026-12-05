{ inputs, ... }:

{
  imports = [
    inputs.nixos-hardware.nixosModules.gigabyte-b550
    ./hardware-configuration.nix
    ./disks.nix
    ../../modules/system/boot.nix
    ../../modules/system/eac.nix
    ../../modules/system/common.nix
    ../../modules/system/hardware.nix
    ../../modules/system/networking.nix
    ../../modules/system/desktop.nix
    ../../modules/system/services.nix
    ../../modules/system/users.nix
    ../../modules/system/packages.nix
  ];

  networking.hostName = "yassin-nixos";
  system.stateVersion = "26.11";
}
