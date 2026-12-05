{ pkgs, ... }:

{
  # HP printing through CUPS/HPLIP.
  services.printing = {
    enable = true;
    drivers = [ pkgs.hplip ];
    openFirewall = true;
  };

  services.avahi = {
    enable = true;
    nssmdns4 = true;
    openFirewall = true;
  };

  programs.system-config-printer.enable = true;
}
