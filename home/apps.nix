{ inputs, pkgs, ... }:

let
  system = pkgs.stdenv.hostPlatform.system;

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
  home.packages =
    (with pkgs; [
      brave
      heroic
    ])
    ++ [ discord ]
    ++ (with inputs.llm-agents.packages.${system}; [
      antigravity-cli
      cli-proxy-api
      codex
      herdr
      opencode2
    ]);

  programs.btop.enable = true;
  programs.ghostty.enable = true;

  # Use nixpkgs' proton-ge-bin, which is updated with nixos-unstable.
  # Heroic scans ~/.config/heroic/tools/proton.
  home.file.".config/heroic/tools/proton/${pkgs.proton-ge-bin.version}".source =
    pkgs.proton-ge-bin.steamcompattool;

  home.sessionVariables = {
    BROWSER = "brave";
    TERMINAL = "ghostty";
  };
}
