{ config, pkgs, ... }:

{
  programs = {
    steam = {
      enable = true;
      extraCompatPackages = [ pkgs.proton-ge-bin ];
      extraPackages = [
        config.programs.gamemode.package
        config.programs.gamescope.package
        pkgs.mangohud
      ];
      protontricks.enable = true;
    };

    gamemode = {
      enable = true;
      settings.general = {
        renice = 5;
        igpu_power_threshold = -1;
      };
    };

    gamescope.enable = true;
  };
}
