{ pkgs, ... }:

{
  home.packages = [
    (pkgs.brave.override {
      commandLineArgs = "--password-store=kwallet6";
    })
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
