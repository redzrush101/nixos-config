{ pkgs, llmAgentsPackages, ... }:

{
  home.packages =
    (with llmAgentsPackages; [
      antigravity-cli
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
