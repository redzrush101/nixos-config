{ pkgs, username, ... }:

{
  environment.systemPackages = with pkgs; [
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
