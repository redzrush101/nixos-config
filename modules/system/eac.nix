{ pkgs, ... }:

{
  # Signed CachyOS EAC kernel and CachyOS-signed systemd-boot.
  cachyos-eac.enable = true;

  # NixOS compatibility for Epic's EAC installer/authorization prompt.
  services.epic-eac.enable = true;

  # Epic's Linux EAC v2 service, packaged for NixOS. This is not a game
  # launcher; it replaces the service step Epic's launcher would normally run.
  services.easyanticheat-eos = {
    enable = true;
    authorizedUsers = [ "yassin" ];
  };

  environment.systemPackages = with pkgs; [
    cachyosKernels.cachyos-eac-signing-key
    efibootmgr
    sbctl
    sbsigntool
    tpm2-tools
  ];

  # `sudo sbctl enroll-keys --custom` reads db certificates from here.
  # Use C+ (regular-file copy): sbctl ignores symlinks in this directory.
  # Do not sign the CachyOS kernel or systemd-boot with your own key.
  systemd.tmpfiles.rules = [
    "d /var/lib/sbctl/keys/custom/db 0700 root root -"
    "C+ /var/lib/sbctl/keys/custom/db/cachyos-eac-ca.crt 0644 root root - ${pkgs.cachyosKernels.cachyos-eac-signing-key}/cachyos-eac-ca.crt"
  ];
}
