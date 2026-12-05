{ pkgs, ... }:

{
  # System zsh (Home Manager configures the interactive shell for yassin).
  programs.zsh.enable = true;
  environment.shells = [ pkgs.zsh ];
  users.defaultUserShell = pkgs.zsh;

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

    # Passwordless SSH: this key is the only SSH credential. The local
    # console password is managed imperatively with `passwd`; no password
    # hash is committed to the repository.
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIA7QWJ8325mbbtYWXw4CQNZMxykxj7eQcQWbNwXUf6tB yassin@yassin-nixos"
    ];
  };
}
