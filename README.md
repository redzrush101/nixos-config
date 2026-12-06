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
GitHub release. The weekly package workflow builds and proposes updates as a pull
request. Run `./scripts/update-packages.sh` to update them locally. After a push
to `main`, the cache workflow publishes the iLoader and MTKClient closures to
`redzrush101-nixos-config`. The Nix daemon configures the signed caches for
ordinary builds.

The daily Easy Anti-Cheat workflow checks for a new service flake revision,
builds the pinned package, and proposes a pull request. The workflow token needs
permission to create pull requests in the repository's Actions settings.

## Gaming (EAC)

`modules/nixos/gaming/eac.nix` enables the signed CachyOS EAC kernel,
CachyOS-signed systemd-boot, and the socket-activated Epic service for Heroic.
The host uses a temporary AMD-specific pin to signed `7.3.7-3` for
CVE-2026-139281. Remove the temporary overlay once the upstream Nix flake
selects that release or newer.

The CachyOS CA is already enrolled on this machine. If firmware is reset, restore
the enrollment using the [CachyOS Secure Boot procedure](https://wiki.cachyos.org/configuration/easy_anti_cheat/#if-you-already-use-secure-boot).
Keep the existing PK, KEK and Microsoft entries, and keep an offline backup of
the sbctl keys. Use the original vendor-signed EFI images.

Before booting a kernel change, build the host and verify its signatures:

```bash
nix build --no-link .#checks.x86_64-linux.host .#checks.x86_64-linux.eac-signatures
sudo nixos-rebuild boot --flake .#yassin-nixos
```

Keep the working generation available in the boot menu until the new generation
has booted and completed a Fortnite match through Heroic. The EAC service can
be inspected with `systemctl status easyanticheat_eos.socket`.

## SSH

OpenSSH is disabled. Use Tailscale SSH:

```bash
ssh yassin@100.112.58.26
```

Access is controlled by the tailnet ACL. If Tailscale rejects the connection,
add an SSH rule in the Tailscale admin console. Port 22 is closed.

The local console password is managed with `passwd`.

## Notes

- Public DNS uses Quad9 via DNS-over-TLS. Tailscale supplies its own split DNS.
- Disk: Btrfs with `zstd:3`; EFI at `/boot`; weekly fstrim.
- Select the stable GE-Proton path in Heroic once. It is also available in
  Steam's compatibility-tool list.
- Open Sober's settings to enable controllers or Discord Rich Presence on a
  fresh profile. Its Flatpak override grants GPU and input access, and logind
  grants controller access to the active desktop session.
- MangoHud, GameMode, and Gamescope are installed for per-game launch options.
- `mtkclient` (CLI `mtk`, GUI `mtk_gui`) runs without root; system udev rules
  grant active desktop sessions access to MediaTek BROM/preloader devices.
- `adb` and `fastboot` come from `android-tools`; systemd's uaccess rules grant
  non-root access to Android devices.
- `iloader` sideloads iOS apps; `usbmuxd` handles device access without root.
- Run `gh auth login` after first login.
