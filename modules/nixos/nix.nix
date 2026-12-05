{ ... }:

{
  nixpkgs.config.allowUnfree = true;

  nix = {
    settings = {
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      auto-optimise-store = true;
      trusted-users = [
        "root"
        "@wheel"
      ];

      # Binary caches for llm-agents.nix and the CachyOS EAC kernel.
      extra-substituters = [
        "https://cache.numtide.com"
        "https://cache.lantian.pub/lantian"
        "https://redzrush101-nixos-config.cachix.org"
      ];
      extra-trusted-public-keys = [
        "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
        "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ="
        "redzrush101-nixos-config.cachix.org-1:QF5UN8QpKSNInnccZzLdB1SJ/2d/FM3vE81cmytaR4M="
      ];
    };

    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 14d";
    };
  };
}
