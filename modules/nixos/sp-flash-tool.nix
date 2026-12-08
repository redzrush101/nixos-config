{ pkgs, ... }:

{
  environment.systemPackages = [ pkgs.sp-flash-tool ];

  # Package ships 69-sp-flash-tool.rules (MediaTek 0e8d/1004 USB + ttyACM
  # uaccess, ModemManager ignore) under lib/udev/rules.d, so a seated user
  # can flash without sudo.
  services.udev.packages = [ pkgs.sp-flash-tool ];
}
