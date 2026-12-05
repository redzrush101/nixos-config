{ ... }:

{
  services.flatpak = {
    enable = true;

    # Sober is only distributed as a Flatpak.
    packages = [ "org.vinegarhq.Sober" ];

    # Sober's manifest grants dri but not input devices. Controllers need
    # /dev/input access; "all" also covers virtual gamepads used by Steam.
    overrides.settings."org.vinegarhq.Sober".Context.devices = [ "all" ];

    update.auto = {
      enable = true;
      onCalendar = "weekly";
    };
  };
}
