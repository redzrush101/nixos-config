{ pkgs, ... }:

{
  environment.systemPackages = [ pkgs.mtkclient ];

  # Apply active-seat ACLs for the vendors supported by upstream 52-mtk.rules.
  # This must run before systemd applies its seat ACLs in 73-seat-late.rules.
  services.udev.packages = [
    (pkgs.writeTextFile {
      name = "mtkclient-udev-rules";
      destination = "/lib/udev/rules.d/52-mtk.rules";
      text = ''
        SUBSYSTEM=="usb", ENV{DEVTYPE}=="usb_device", ATTR{idVendor}=="0e8d|1004|22d9|0fce", MODE="0660", TAG+="uaccess"
      '';
    })
  ];
}
