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

    # Local pin so the rolling Epic URL can be refreshed by our own updater.
    package = pkgs.callPackage ../../../pkgs/easyanticheat-eos { };
  };

  environment.systemPackages = with pkgs; [
    cachyosKernels.cachyos-eac-signing-key
    efibootmgr
    sbctl
    sbsigntool
    tpm2-tools
  ];

  # The automatic enrollment service reads db certificates from here.
  # Use C+ (regular-file copy): sbctl ignores symlinks in this directory.
  # Do not sign the CachyOS kernel or systemd-boot with your own key.
  systemd.tmpfiles.rules = [
    "d /var/lib/sbctl/keys/custom/db 0700 root root -"
    "C+ /var/lib/sbctl/keys/custom/db/cachyos-eac-ca.crt 0644 root root - ${pkgs.cachyosKernels.cachyos-eac-signing-key}/cachyos-eac-ca.crt"
  ];

  # Append the CachyOS CA to the existing Secure Boot db if it is missing.
  # --partial db only updates db, so PK/KEK and the Microsoft keys stay intact.
  # This is a no-op on systems where the CA is already enrolled.
  systemd.services.cachyos-eac-enroll-key = {
    description = "Enroll the CachyOS EAC CA into the Secure Boot db";
    wantedBy = [ "multi-user.target" ];
    after = [ "systemd-remount-fs.service" ];
    unitConfig.ConditionPathExists = "/sys/firmware/efi/efivars";
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = pkgs.writeShellScript "enroll-cachyos-eac-key" ''
        set -euo pipefail

        if ${pkgs.sbctl}/bin/sbctl list-enrolled-keys | ${pkgs.gnugrep}/bin/grep -q 'CachyOS EAC CA'; then
          echo "CachyOS EAC CA is already enrolled"
          exit 0
        fi

        if [ ! -f /var/lib/sbctl/keys/PK/PK.key ] \
          || [ ! -f /var/lib/sbctl/keys/KEK/KEK.key ] \
          || [ ! -f /var/lib/sbctl/keys/db/db.key ]; then
          echo "sbctl key hierarchy is not initialized; skipping automatic enrollment" >&2
          exit 0
        fi

        echo "Appending CachyOS EAC CA to the existing Secure Boot db"
        ${pkgs.sbctl}/bin/sbctl enroll-keys --append --custom --microsoft --partial db
      '';
    };
  };
}
