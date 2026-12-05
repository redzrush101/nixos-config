{ pkgs, username, ... }:

{
  # System zsh (Home Manager configures the interactive shell for yassin).
  programs.zsh.enable = true;

  users.groups = {
    scanner = { };
    bluetooth = { };
    plugdev = { };
  };

  users.users.${username} = {
    isNormalUser = true;
    uid = 1000;
    description = "Yassin";
    shell = pkgs.zsh;

    extraGroups = [
      "wheel"
      "networkmanager"
      "video"
      "audio"
      "input"
      "render"
      "lp"
      "scanner"
      "bluetooth"
      "plugdev"
      "dialout"
      "kvm"
      "gamemode"
    ];
  };
}
