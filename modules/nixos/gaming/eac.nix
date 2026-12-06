{
  config,
  lib,
  pkgs,
  username,
  ...
}:

{
  # Keep upstream's signed bootloader, kernel policy and EAC module.
  cachyos-eac.enable = true;

  # Temporary AMD-host pin for CVE-2026-139281. Upstream's flake still selects
  # 7.3.5-2 because its NVIDIA userspace pin cannot use the newer modules.
  # The override expires automatically when upstream ships at least 7.3.7-3.
  nixpkgs.overlays = lib.mkAfter [
    (
      final: prev:
      let
        upstream = prev.cachyosKernels;
        version = "7.3.7-3";
        fetchPackage =
          name: hash:
          let
            archive = "${name}-${version}-x86_64.pkg.tar.zst";
          in
          final.fetchurl {
            urls = [
              "https://cdn.cachyos.org/repo/x86_64/cachyos/${archive}"
              "https://archive.cachyos.org/archive/cachyos/${archive}"
            ];
            inherit hash;
          };
        kernel = upstream.linux-cachyos-eac.override {
          inherit version;
          src = fetchPackage "linux-cachyos-eac" "sha256-HwFpVfMGTW0ui8KSYP62ps7hXAXOqGVqk1t1kNNNTMM=";
          headerSrc = fetchPackage "linux-cachyos-eac-headers" "sha256-ti47O9YNXcJ2No9Z6FB6GKnHRYm3Id+Hf8iPH+nbyF8=";
        };
      in
      {
        cachyosKernels =
          if lib.versionOlder upstream.linux-cachyos-eac.version version then
            upstream
            // {
              linux-cachyos-eac = kernel;
              linuxPackages-cachyos-eac = (final.linuxPackagesFor kernel).extend (
                _: _: {
                  nvidiaPackages = throw "The temporary CachyOS EAC pin is for this AMD host.";
                  zfs_cachyos = throw "The temporary CachyOS EAC pin does not include signed ZFS modules.";
                }
              );
            }
          else
            upstream;
      }
    )
  ];

  # Heroic uses Epic's socket-activated service from the pinned EAC flake.
  services.easyanticheat-eos = {
    enable = true;
    authorizedUsers = [ username ];
  };

  # The upstream service creates authorization markers for current users.
  # Remove UID markers left behind when the declarative list changes.
  systemd.services.easyanticheat-eos-authorize.postStart = ''
    keep=()
    for user in ${lib.escapeShellArgs config.services.easyanticheat-eos.authorizedUsers}; do
      if uid="$(${pkgs.coreutils}/bin/id -u "$user")"; then
        keep+=(! -name "$uid")
      fi
    done
    auth_dir=/var/lib/easyanticheat_eos/authorizedusers
    ${pkgs.findutils}/bin/find "$auth_dir" -maxdepth 1 -regextype posix-extended -type f -regex '.*/[0-9]+' "''${keep[@]}" -delete
  '';

  # Firmware enrollment is persistent. Keep the CA and inspection tools handy
  # for verifying signatures and recovering after a firmware reset.
  environment.systemPackages = with pkgs; [
    cachyosKernels.cachyos-eac-signing-key
    efibootmgr
    sbctl
    sbsigntool
    tpm2-tools
  ];
}
