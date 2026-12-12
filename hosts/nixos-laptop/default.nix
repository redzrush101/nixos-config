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

  # Lid close turns the display off via PowerDevil instead of suspending.
  # (Suspend targets stay masked, so nothing can suspend this machine.)
  # lidAction=64 is PowerDevil's TurnOffScreen. User tweaks made in the
  # Plasma UI land in ~/.config and take precedence over these defaults.
  environment.etc."xdg/powermanagementprofilesrc".text = ''
    [AC][HandleButtonEvents]
    lidAction=64

    [Battery][HandleButtonEvents]
    lidAction=64

    [LowBattery][HandleButtonEvents]
    lidAction=64
  '';

  # Suspend, hibernate and hybrid sleep are disabled on this machine.
  systemd.targets = {
    sleep.enable = false;
    suspend.enable = false;
    hibernate.enable = false;
    hybrid-sleep.enable = false;
  };

  services = {
    logind.settings.Login = {
      HandleSuspendKey = "ignore";
      HandleHibernateKey = "ignore";
      HandleLidSwitch = "ignore";
      HandleLidSwitchExternalPower = "ignore";
      HandleLidSwitchDocked = "ignore";
    };

    # T3 fleet: declarative server. Port 443 belongs to cli-proxy-api, so
    # T3 serves Tailnet HTTPS on 8443 instead. Tailscale-only: loopback
    # bind + `tailscale serve` HTTPS. No raw LAN/tailnet :3773.
    t3code = {
      enable = true;
      lan = false;
      host = "127.0.0.1";
      tailscaleHttpsPort = 8443;
    };
    # Long-run hang trap (two silent hard hangs in one day after 10 stable
    # days): lockup panics + hardware watchdog + sar history + heartbeat.
    hang-debug.enable = true;
    tailscaleServe.extraMappings = [
      {
        httpsPort = 443;
        target = "http://127.0.0.1:8317";
      }
    ];
  };

  networking.hostName = hostname;

  system.stateVersion = "26.05";
}
