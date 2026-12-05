{
  networking = {
    networkmanager = {
      enable = true;
      wifi.backend = "iwd";
      dns = "systemd-resolved";
    };

    firewall = {
      enable = true;

      # LocalSend: TCP transfers plus UDP multicast discovery.
      allowedTCPPorts = [ 53317 ];
      allowedUDPPorts = [ 53317 ];
    };
  };

  # Quad9, encrypted system-wide with DNS-over-TLS. Using Quad9's IPs with
  # their hostname enables TLS certificate validation and SNI.
  services.resolved = {
    enable = true;
    settings.Resolve = {
      DNS = [
        "9.9.9.9#dns.quad9.net"
        "149.112.112.112#dns.quad9.net"
        "2620:fe::fe#dns.quad9.net"
        "2620:fe::9#dns.quad9.net"
      ];
      DNSOverTLS = "yes";
      DNSSEC = "true";
      Domains = [ "~." ];
      FallbackDNS = [ ];
      Cache = "yes";
    };
  };
}
