{ pkgs, username, ... }:

{
  environment.systemPackages = with pkgs; [
    # adb/fastboot; systemd >= 258 provides the non-root uaccess rules.
    android-tools
    curl
    git
    vim
    wget
  ];

  programs.nh = {
    enable = true;
    flake = "/home/${username}/Dokumente/nixos";
  };
}
