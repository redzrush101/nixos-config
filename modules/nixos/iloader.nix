{ pkgs, ... }:

{
  environment.systemPackages = [ pkgs.iloader ];

  # iloader talks to iOS devices through usbmuxd, which handles the USB
  # device access as a system service, so no root is needed.
  services.usbmuxd.enable = true;
}
