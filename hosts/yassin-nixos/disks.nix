let
  btrfsUuid = "fc69a7cd-6a34-497f-b922-907742805d79";
  btrfsOptions = [
    "compress=zstd:3"
    "noatime"
  ];
in
{
  fileSystems = {
    "/" = {
      device = "/dev/disk/by-uuid/${btrfsUuid}";
      fsType = "btrfs";
      options = [ "subvol=@" ] ++ btrfsOptions;
    };

    "/home" = {
      device = "/dev/disk/by-uuid/${btrfsUuid}";
      fsType = "btrfs";
      options = [ "subvol=@home" ] ++ btrfsOptions;
    };

    "/nix" = {
      device = "/dev/disk/by-uuid/${btrfsUuid}";
      fsType = "btrfs";
      options = [ "subvol=@nix" ] ++ btrfsOptions;
    };

    "/var/log" = {
      device = "/dev/disk/by-uuid/${btrfsUuid}";
      fsType = "btrfs";
      options = [ "subvol=@log" ] ++ btrfsOptions;
    };

    "/boot" = {
      device = "/dev/disk/by-uuid/B6F0-051E";
      fsType = "vfat";
      options = [
        "fmask=0077"
        "dmask=0077"
      ];
    };
  };
}
