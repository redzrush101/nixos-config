# Yassin's NixOS configuration

NixOS configuration for `yassin-nixos`. It is not managed from `/etc/nixos`.

## Rebuild

```bash
sudo nixos-rebuild switch --flake ~/Dokumente/nixos#yassin-nixos
```

`nhs` runs `nh os switch`; `nfu` updates the flake inputs.

## Layout

- `hosts/yassin-nixos/` — host identity, hardware, and disks.
- `modules/nixos/` — NixOS modules.
- `modules/home/` — Home Manager modules.
- `pkgs/` — packages pinned to upstream releases/commits.

## Updates

`pkgs/mtkclient` follows upstream `main`; `pkgs/iloader` follows the latest
GitHub release. `.github/workflows/update-packages.yml` refreshes both weekly
and pushes the built packages to the `redzrush101-nixos-config` Cachix cache.
Run `./scripts/update-packages.sh` to update them manually.

The Easy Anti-Cheat service binary uses a rolling Epic URL, so
`.github/workflows/update-eac.yml` refreshes that pin daily.

## Gaming (EAC)

`modules/nixos/gaming/eac.nix` enables the CachyOS EAC kernel and signed
systemd-boot. The CachyOS CA is staged in sbctl's custom db, and a boot-time
oneshot appends it to the firmware db if it is missing (only `db` is changed;
PK/KEK and Microsoft keys are preserved).

## SSH

OpenSSH is disabled. Use Tailscale SSH:

```bash
ssh yassin@100.112.58.26
```

Access is controlled by the tailnet ACL. If Tailscale rejects the connection,
add an SSH rule in the Tailscale admin console. Port 22 is closed.

The local console password is managed with `passwd`.

## Notes

- DNS: Quad9 via DNS-over-TLS.
- Disk: Btrfs with `zstd:3`; EFI at `/boot`; weekly fstrim.
- Proton-GE is linked for Heroic and exposed to Steam as an extra compatibility
  tool.
- MangoHud, GameMode, and Gamescope are installed for per-game launch options.
- `mtkclient` (CLI `mtk`, GUI `mtk_gui`) runs without root; system udev rules
  grant access to MediaTek BROM/preloader devices.
- `adb` and `fastboot` come from `android-tools`; systemd's uaccess rules grant
  non-root access to Android devices.
- `iloader` sideloads iOS apps; `usbmuxd` handles device access without root.
- Run `gh auth login` after first login.
