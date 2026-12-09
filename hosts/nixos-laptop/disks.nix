{
  fileSystems = {
    "/" = {
      device = "/dev/disk/by-uuid/8b9b50b5-91de-4269-b833-a6998199a944";
      fsType = "btrfs";
      options = [
        "compress=zstd"
        "noatime"
      ];
    };

    "/boot" = {
      device = "/dev/disk/by-uuid/B801-7FDF";
      fsType = "vfat";
      options = [
        "fmask=0022"
        "dmask=0022"
      ];
    };
  };

  swapDevices = [
    {
      device = "/swapfile";
      size = 16 * 1024;
      randomEncryption.enable = true;
    }
  ];
}
