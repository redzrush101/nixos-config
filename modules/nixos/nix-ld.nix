{ pkgs, ... }:

{
  # Run unpatched generic-Linux binaries (e.g. t3's pinned background-service
  # runtime, which t3 downloads on `t3 up` and verifies by executing it).
  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      stdenv.cc.cc.lib
    ];
  };
}
