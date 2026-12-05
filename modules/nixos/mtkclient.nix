{ pkgs, ... }:

{
  environment.systemPackages = [ pkgs.mtkclient ];

  # The package ships upstream's 52-mtk.rules (MODE="0666" + uaccess) for
  # MediaTek USB IDs, so BROM/preloader devices work without root. The user
  # already has plugdev/dialout in users.nix for the remaining device nodes.
  services.udev.packages = [ pkgs.mtkclient ];
}
