{ lib, pkgs, ... }:

{
  home.packages = [
    pkgs.heroic
    pkgs.mangohud
  ];

  # Use nixpkgs' proton-ge-bin, which is updated with nixos-unstable.
  # Heroic scans ~/.config/heroic/tools/proton. The stable directory name
  # keeps Heroic's selected Proton path valid across proton-ge-bin updates.
  home.file.".config/heroic/tools/proton/GE-Proton".source = pkgs.proton-ge-bin.steamcompattool;

  # Heroic stores its selected Proton version in runtime JSON. Reconcile only
  # the relevant keys so the stable GE-Proton link stays selected across
  # rebuilds without managing Heroic's credentials or other settings.
  home.activation.heroicProton = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    heroic_dir="$HOME/.config/heroic"
    proton_bin="$heroic_dir/tools/proton/GE-Proton/proton"
    proton_tools="$heroic_dir/tools/proton/"

    if [ -f "$heroic_dir/config.json" ]; then
      tmp="$(${pkgs.coreutils}/bin/mktemp "$heroic_dir/config.json.XXXXXX")"
      if ${pkgs.jq}/bin/jq --arg bin "$proton_bin" \
        '.defaultSettings.wineVersion = {bin: $bin, name: "GE-Proton", type: "proton"}' \
        "$heroic_dir/config.json" > "$tmp"; then
        ${pkgs.coreutils}/bin/chmod --reference="$heroic_dir/config.json" "$tmp"
        ${pkgs.coreutils}/bin/mv "$tmp" "$heroic_dir/config.json"
      else
        ${pkgs.coreutils}/bin/rm -f "$tmp"
      fi
    fi

    if [ -d "$heroic_dir/GamesConfig" ]; then
      for game_config in "$heroic_dir"/GamesConfig/*.json; do
        [ -e "$game_config" ] || continue
        tmp="$(${pkgs.coreutils}/bin/mktemp "$game_config.XXXXXX")"
        if ${pkgs.jq}/bin/jq --arg bin "$proton_bin" --arg tools "$proton_tools" '
          walk(
            if type == "object"
              and has("wineVersion")
              and (.wineVersion.type? == "proton")
              and (.wineVersion.bin? | type == "string")
              and (.wineVersion.bin | startswith($tools))
              and (.wineVersion.bin | split("/")[-2] | startswith("GE-Proton"))
            then (.wineVersion.bin = $bin) | (.wineVersion.name = "GE-Proton")
            else . end
          )
        ' "$game_config" > "$tmp"; then
          ${pkgs.coreutils}/bin/chmod --reference="$game_config" "$tmp"
          ${pkgs.coreutils}/bin/mv "$tmp" "$game_config"
        else
          ${pkgs.coreutils}/bin/rm -f "$tmp"
        fi
      done
    fi
  '';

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
