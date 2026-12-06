{ pkgs, ... }:

{
  # HP printing through CUPS/HPLIP.
  services.printing = {
    enable = true;
    drivers = [ pkgs.hplip ];
  };

  services.avahi = {
    enable = true;
    package = pkgs.avahi.overrideAttrs (old: {
      patches = (old.patches or [ ]) ++ [
        (pkgs.fetchurl {
          name = "avahi-CVE-2026-59987.patch";
          url = "https://github.com/avahi/avahi/commit/41c005670c596e1f7c5fc00c5a47cffa8185ef25.diff";
          hash = "sha256-STQ9MPcWkt2dKaIWtFBvTk/qWZNE+bNJPmKOqd6OGDo=";
        })
      ];
    });
    nssmdns4 = true;
    openFirewall = true;
  };

  programs.system-config-printer.enable = true;
}
