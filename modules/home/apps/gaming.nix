{ lib, pkgs, ... }:

{
  home.packages = [ pkgs.heroic ];

  # Use nixpkgs' proton-ge-bin, which is updated with nixos-unstable.
  # Heroic scans ~/.config/heroic/tools/proton.
  home.file.".config/heroic/tools/proton/${pkgs.proton-ge-bin.version}".source =
    pkgs.proton-ge-bin.steamcompattool;

  # Sober's gamepad permission defaults to off. Merge it into the app's
  # generated config without overwriting the rest of its settings.
  home.activation.soberGamepadPermission = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    sober_config="$HOME/.var/app/org.vinegarhq.Sober/config/sober/config.json"
    if [ -f "$sober_config" ]; then
      tmp="$sober_config.tmp"
      if ${pkgs.jq}/bin/jq '.["allow_gamepad_permission"] = true' "$sober_config" > "$tmp"; then
        ${pkgs.coreutils}/bin/mv "$tmp" "$sober_config"
      else
        ${pkgs.coreutils}/bin/rm -f "$tmp"
      fi
    fi
  '';
}
