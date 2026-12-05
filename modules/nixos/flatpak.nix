{ ... }:

{
  services.flatpak = {
    enable = true;

    # Sober is only distributed as a Flatpak.
    packages = [ "org.vinegarhq.Sober" ];

    # Sober's manifest grants dri but not input devices. Controllers need
    # /dev/input access; "all" also covers virtual gamepads used by Steam.
    overrides.settings."org.vinegarhq.Sober".Context = {
      devices = [ "all" ];

      # Discord Rich Presence IPC sockets (native and Flatpak Discord).
      filesystems = [
        "xdg-run/discord-ipc-0"
        "xdg-run/app/com.discordapp.Discord:create"
      ];
    };

    update.auto = {
      enable = true;
      onCalendar = "weekly";
    };
  };
}
