{
  hardware = {
    enableRedistributableFirmware = true;

    bluetooth = {
      enable = true;
      powerOnBoot = true;
    };
  };

  services.fstrim.enable = true;

  # Compressed swap for memory pressure from games and desktop applications.
  zramSwap = {
    enable = true;
    memoryPercent = 25;
  };
}
