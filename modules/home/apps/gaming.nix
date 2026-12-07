{ pkgs, ... }:

{
  home.packages = [
    pkgs.heroic
    pkgs.umu-launcher
  ];

  programs.mangohud = {
    enable = true;
    settings = {
      fps = true;
      frame_timing = true;
      cpu_stats = true;
      gpu_stats = true;
      gpu_temp = true;
      vram = true;
      ram = true;
      toggle_hud = "Shift_R+F12";
    };
  };

  # Heroic scans this directory. Its selected Proton executable stays at the
  # same path across updates, and Heroic owns the per-game/default selection.
  home.file.".config/heroic/tools/proton/GE-Proton".source = pkgs.proton-ge-bin.steamcompattool;
}
