{ ... }:

{
  services.flatpak = {
    enable = true;

    # Sober is only distributed as a Flatpak.
    packages = [ "org.vinegarhq.Sober" ];

    overrides = {
      # Replace the previous override to revoke its broad device grant.
      writeMode = "replace";
      settings."org.vinegarhq.Sober".Context = {
        devices = [
          "dri"
          "input"
        ];

        # Discord Rich Presence IPC sockets (native and Flatpak Discord).
        filesystems = [
          "xdg-run/discord-ipc-0"
          "xdg-run/app/com.discordapp.Discord:create"
        ];
      };
    };

    update.auto.enable = true;
  };
}
