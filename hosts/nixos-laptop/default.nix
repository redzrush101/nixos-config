{ hostname, lib, ... }:

{
  imports = [
    ./hardware-configuration.nix
    ./disks.nix
    ../../modules/nixos
    ../../modules/nixos/desktop/keyboard.nix
    ../../modules/nixos/desktop/plasma.nix
    ../../modules/nixos/printing.nix
    ../../modules/nixos/tailscale.nix
  ];

  # No signed CachyOS bootloader on this machine; use plain systemd-boot.
  boot.loader.systemd-boot.enable = true;

  # The internal RTL8723DE is unreliable; the USB Wi-Fi adapters used on
  # this machine need wpa_supplicant instead of iwd.
  boot.blacklistedKernelModules = [ "rtw88_8723de" ];
  networking.networkmanager.wifi.backend = lib.mkForce "wpa_supplicant";

  # Suspend, hibernate and hybrid sleep are disabled on this machine.
  systemd.targets = {
    sleep.enable = false;
    suspend.enable = false;
    hibernate.enable = false;
    hybrid-sleep.enable = false;
  };

  services.logind.settings.Login = {
    HandleSuspendKey = "ignore";
    HandleHibernateKey = "ignore";
    HandleLidSwitch = "ignore";
    HandleLidSwitchExternalPower = "ignore";
    HandleLidSwitchDocked = "ignore";
  };

  networking.hostName = hostname;

  # nh inspects the system flake at its location on this machine.
  programs.nh.flake = lib.mkForce "/etc/nixos";

  system.stateVersion = "26.05";
}
