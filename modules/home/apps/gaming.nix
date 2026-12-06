{ pkgs, ... }:

{
  home.packages = [
    pkgs.heroic
    pkgs.mangohud
  ];

  # Heroic scans this directory. Its selected Proton executable stays at the
  # same path across updates, and Heroic owns the per-game/default selection.
  home.file.".config/heroic/tools/proton/GE-Proton".source = pkgs.proton-ge-bin.steamcompattool;
}
