{ pkgs, ... }:

{
  users.groups = {
    networkmanager = { };
    scanner = { };
    bluetooth = { };
    plugdev = { };
  };

  users.users.yassin = {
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
    ];

    initialHashedPassword = "$6$B8lveYnpbjvCJHM/$yYxRrrG3JLxMBxZ0Gguf88yRQnkpubcMBxKFQib/WWeNjRB0YgsDihgk8lJhQMJ4RBqozDz1OPJynXHrJcmmD.";
  };
}
