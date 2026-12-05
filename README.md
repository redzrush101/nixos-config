# Yassin's NixOS configuration

This is the only NixOS configuration for this machine. It is not managed from
`/etc/nixos`.

## Rebuild

```bash
sudo nixos-rebuild switch --flake ~/Dokumente/nixos#yassin-nixos
```

The `nrs` shell alias does the same thing, and `nhs` uses `nh os switch`.
`nfu` updates the flake inputs.

## Layout

- `hosts/yassin-nixos/` – host hardware, disks and hostname/state version
- `modules/system/` – NixOS modules (boot, hardware, networking, desktop, services, users)
- `home/` – Home Manager modules (zsh, git/gh, apps, KDE/browser defaults)

The GIGABYTE B550 suspend workaround is imported from
`nixos-hardware.nixosModules.gigabyte-b550`.

## Format

```bash
nix fmt
```

## Notes

- DNS: Quad9 system-wide via DNS-over-TLS (`systemd-resolved`).
- Disk: Btrfs with `zstd:3` compression; EFI at `/boot`; fstrim is enabled weekly.
- Proton-GE: the latest `proton-ge-bin` from nixpkgs is linked into Heroic's
  `~/.config/heroic/tools/proton`.
- After first login run `gh auth login` to authenticate GitHub.
