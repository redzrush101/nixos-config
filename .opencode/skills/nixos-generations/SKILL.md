---
name: NixOS Generations
description: Inspect and clean up NixOS system generations while preserving working boot entries
---

# NixOS generations

This host uses systemd-boot and a CachyOS-signed EAC kernel. Use this skill for
generation or boot-menu cleanup. Generation numbers are identifiers and need no
renumbering.

## Inspect

```bash
sudo nix-env -p /nix/var/nix/profiles/system --list-generations
readlink -f /run/current-system /run/booted-system /nix/var/nix/profiles/system
sudo bootctl list --no-pager
df -h /boot
```

Compare the store paths. The selected profile, the activated system, and the
booted system can differ after a rebuild. A NixOS boot entry's `init=` argument
identifies its system closure.

## Clean up selected old generations

Keep the booted and selected profiles and a tested recovery generation. Once the
user has chosen the generations to delete, pass their numbers to
`nix-env -p /nix/var/nix/profiles/system --delete-generations`. Use the normal
`sudo nixos-rebuild boot --flake ~/Dokumente/nixos#yassin-nixos` command whenever
the boot entries need to be regenerated from the system profiles. It can stage
the checkout's current configuration, so evaluate and build that configuration
first.

Check `bootctl list` after the operation. The systemd-boot limit is set in
`modules/nixos/boot.nix`, and the age-based garbage collection policy is in
`modules/nixos/nix.nix`.
