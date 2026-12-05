{ lib, pkgs, ... }:

{
  home.packages = [ pkgs.heroic ];

  # Use nixpkgs' proton-ge-bin, which is updated with nixos-unstable.
  # Heroic scans ~/.config/heroic/tools/proton.
  home.file.".config/heroic/tools/proton/${pkgs.proton-ge-bin.version}".source =
    pkgs.proton-ge-bin.steamcompattool;

  # Sober's gamepad permission defaults to off. Seed the config if Sober has
  # never run, otherwise merge the key without overwriting other settings.
  home.activation.soberGamepadPermission = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    sober_config="$HOME/.var/app/org.vinegarhq.Sober/config/sober/config.json"
    if [ ! -f "$sober_config" ]; then
      ${pkgs.coreutils}/bin/mkdir -p "$(${pkgs.coreutils}/bin/dirname "$sober_config")"
      ${pkgs.jq}/bin/jq -n '{
        allow_gamepad_permission: true,
        close_on_leave: true,
        discord_rpc_enabled: true,
        discord_rpc_show_join_button: false,
        enable_gamemode: true,
        enable_hidpi: false,
        enable_mobile_home_screen: false,
        graphics_optimization_mode: "balanced",
        server_location_indicator_enabled: false,
        touch_mode: "off",
        use_console_experience: false,
        use_libsecret: false,
        use_opengl: false
      }' > "$sober_config"
    else
      tmp="$sober_config.tmp"
      if ${pkgs.jq}/bin/jq '.["allow_gamepad_permission"] = true | .["discord_rpc_enabled"] = true' "$sober_config" > "$tmp"; then
        ${pkgs.coreutils}/bin/mv "$tmp" "$sober_config"
      else
        ${pkgs.coreutils}/bin/rm -f "$tmp"
      fi
    fi
  '';
}
