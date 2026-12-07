{
  services = {
    xserver.enable = false;
    desktopManager.plasma6.enable = true;
    # Plasma already supplies the Wayland defaults and KWallet PAM setup.
    displayManager.sddm.enable = true;
  };
}
