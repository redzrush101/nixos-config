{ ... }:

{
  boot.loader = {
    systemd-boot.configurationLimit = 10;

    efi.canTouchEfiVariables = true;
  };
}
