# Yassin's NixOS configuration

Single-host, single-user NixOS configuration for `yassin-nixos`. It is not
managed from `/etc/nixos`.

## Rebuild

```bash
sudo nixos-rebuild switch --flake ~/Dokumente/nixos#yassin-nixos
```

The `nhs` shell alias runs `nh os switch` and uses the `NH_FLAKE` path set by
`programs.nh.flake`. `nfu` updates the inputs using the same path.

Validate before switching:

```bash
nix flake check --no-build
nix fmt -- --fail-on-change
nixos-rebuild build --flake .#yassin-nixos
```

## Layout

- `hosts/yassin-nixos/` — host identity, hardware, and Btrfs layout.
- `modules/nixos/` — reusable NixOS modules:
  - baseline: `nix`, `locale`, `hardware`, `networking`, `users`, `packages`
  - selected by the host: `desktop/plasma`, `desktop/keyboard`, `printing`,
    `ssh`, `tailscale`, `gaming/eac`
- `modules/home/` — Home Manager modules:
  - shell/git
  - `desktop/` XDG and KDE settings
  - `apps/` desktop, gaming, and AI tools

The B550 suspend workaround is imported from
`nixos-hardware.nixosModules.gigabyte-b550` in `flake.nix`.

## Input pins

- `nixpkgs` follows `cachyos/nixpkgs` because the CachyOS EAC documentation
  recommends the exact revision its kernel and signed systemd-boot were built
  against.
- `llm-agents` keeps its own nixpkgs pin. Upstream recommends this so its CI
  and binary cache stay usable; following the system nixpkgs is only advised
  when that nixpkgs tracks current `nixpkgs-unstable`.

## Security

- SSH is key-only: `PasswordAuthentication = false`; the public key is in
  `modules/nixos/users.nix`.
- The local console password is managed imperatively with `passwd`; no password
  hash is committed.
- SSH is allowed only for `yassin`. To restrict it to Tailscale, set
  `services.openssh.openFirewall = false` in `modules/nixos/ssh.nix`.

## Notes

- DNS: Quad9 system-wide via DNS-over-TLS (`systemd-resolved`).
- Disk: Btrfs with `zstd:3` compression; EFI at `/boot`; fstrim is enabled
  weekly.
- Proton-GE: the `proton-ge-bin` from nixpkgs is linked into Heroic's
  `~/.config/heroic/tools/proton`.
- After first login run `gh auth login` to authenticate GitHub.
