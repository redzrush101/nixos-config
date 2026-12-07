{ username, ... }:

{
  services.tailscale = {
    enable = true;
    openFirewall = true;
    # Tailscale SSH replaces OpenSSH; tailscaled handles SSH on the
    # tailscale0 interface. Access is still governed by the tailnet ACL.
    extraSetFlags = [
      "--ssh"
      "--operator=${username}"
    ];
  };
}
