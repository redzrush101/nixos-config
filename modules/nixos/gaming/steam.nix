{ pkgs, ... }:

{
  programs.steam = {
    enable = true;

    # Make GE-Proton available in Steam's compatibility-tool list.
    extraCompatPackages = [ pkgs.proton-ge-bin ];
  };

  programs.gamemode.enable = true;

  # Gamescope is used per game via launch options, e.g.:
  # gamescope -W 2560 -H 1440 -f -- %command%
  programs.gamescope = {
    enable = true;
    capSysNice = true;
  };
}
