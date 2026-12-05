{
  # No Xorg server: Plasma and SDDM run Wayland only.
  services.xserver.enable = false;

  services.desktopManager.plasma6.enable = true;

  services.displayManager = {
    defaultSession = "plasma";
    sddm = {
      enable = true;
      wayland = {
        enable = true;
        compositor = "kwin";
      };
    };
  };
}
