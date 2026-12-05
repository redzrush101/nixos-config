{ pkgs, ... }:

let
  # Nixpkgs' Brave wrapper does not read brave-flags.conf; pass the flag
  # through the supported package override instead.
  brave = pkgs.brave.override {
    commandLineArgs = "--password-store=basic";
  };
in
{
  home.packages = [
    brave
    pkgs.discord
    pkgs.localsend
    pkgs.telegram-desktop
  ];

  programs.btop.enable = true;
  programs.ghostty.enable = true;

  home.sessionVariables = {
    BROWSER = "brave";
    TERMINAL = "ghostty";
  };
}
