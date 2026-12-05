{
  fileSystems = {
    "/" = {
      device = "/dev/disk/by-uuid/fc69a7cd-6a34-497f-b922-907742805d79";
      fsType = "btrfs";
      options = [
        "subvol=@"
        "compress=zstd:3"
        "noatime"
      ];
    };

    "/home" = {
      device = "/dev/disk/by-uuid/fc69a7cd-6a34-497f-b922-907742805d79";
      fsType = "btrfs";
      options = [
        "subvol=@home"
        "compress=zstd:3"
        "noatime"
      ];
    };

    "/nix" = {
      device = "/dev/disk/by-uuid/fc69a7cd-6a34-497f-b922-907742805d79";
      fsType = "btrfs";
      options = [
        "subvol=@nix"
        "compress=zstd:3"
        "noatime"
      ];
    };

    "/var/log" = {
      device = "/dev/disk/by-uuid/fc69a7cd-6a34-497f-b922-907742805d79";
      fsType = "btrfs";
      options = [
        "subvol=@log"
        "compress=zstd:3"
        "noatime"
      ];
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

  swapDevices = [ ];
}
