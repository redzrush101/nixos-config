{ pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    curl
    gh
    git
    vim
    wget
  ];

  programs.nh = {
    enable = true;
    flake = "/home/yassin/Dokumente/nixos";
  };
}
