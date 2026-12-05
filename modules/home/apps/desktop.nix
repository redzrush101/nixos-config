{ pkgs, ... }:

let
  # Discord 1.0.170+ refuses to start ("Cannot find module 'discord_desktop_core'")
  # unless build_info.json points at the local modules. Fixed upstream in
  # https://github.com/NixOS/nixpkgs/pull/596428; drop this once nixpkgs includes it.
  discord = pkgs.discord.override {
    unwrappedDiscord = pkgs.discord.unwrappedDiscord.overrideAttrs (old: {
      nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ pkgs.jq ];
      postInstall = (old.postInstall or "") + ''
        for app in $out/opt/*/; do
          jq --arg root "''${app}modules" \
            '. + { disableUpdater: true, localModulesRoot: $root }' \
            "$app/resources/build_info.json" > build_info.json
          install -m444 build_info.json "$app/resources/build_info.json"
        done
      '';
    });
  };
in
{
  home.packages = with pkgs; [
    brave
    discord
  ];

  programs.btop.enable = true;
  programs.ghostty.enable = true;

  home.sessionVariables = {
    BROWSER = "brave";
    TERMINAL = "ghostty";
  };
}
