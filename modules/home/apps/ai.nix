{ pkgs, llmAgentsPackages, ... }:

{
  services.cli-proxy-api.enable = true;

  home.packages =
    (with llmAgentsPackages; [
      antigravity-cli
      cli-proxy-api
      codex
      herdr
      opencode
      opencode2
      t3code
      t3code-desktop
    ])
    ++ (with pkgs; [
      # T3 Code's Antigravity sign-in shells out to `node` for Google OAuth.
      nodejs
    ]);
}
