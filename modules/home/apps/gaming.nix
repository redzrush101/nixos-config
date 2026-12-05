{ pkgs, ... }:

{
  home.packages = [ pkgs.heroic ];

  # Use nixpkgs' proton-ge-bin, which is updated with nixos-unstable.
  # Heroic scans ~/.config/heroic/tools/proton.
  home.file.".config/heroic/tools/proton/${pkgs.proton-ge-bin.version}".source =
    pkgs.proton-ge-bin.steamcompattool;
}
