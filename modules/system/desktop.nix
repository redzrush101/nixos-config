{
  # No Xorg server: Plasma and SDDM run Wayland only.
  services.xserver.enable = false;

  services.xserver.xkb = {
    layout = "us";
    variant = "intl";
    model = "pc105";
  };

  environment.sessionVariables = {
    XKB_DEFAULT_LAYOUT = "us";
    XKB_DEFAULT_VARIANT = "intl";
    XKB_DEFAULT_MODEL = "pc105";
  };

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

  # XWayland is kept for Proton/Heroic and Electron apps. The Plasma session
  # itself and the SDDM greeter are Wayland-only.
  programs.xwayland.enable = true;
}
