{ username, ... }:

{
  # Key-only SSH. Keep the firewall open for direct LAN access; if you only
  # use Tailscale, set openFirewall = false and connect over tailscale0.
  services.openssh = {
    enable = true;
    openFirewall = true;
    settings = {
      PermitRootLogin = "no";
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      AllowUsers = [ username ];
    };
  };
}
