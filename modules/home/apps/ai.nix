{ llmAgentsPackages, ... }:

{
  home.packages = with llmAgentsPackages; [
    antigravity-cli
    cli-proxy-api
    codex
    herdr
    opencode2
  ];
}
