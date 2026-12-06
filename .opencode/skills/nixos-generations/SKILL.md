---
name: NixOS Generations
description: Clean up NixOS systemd-boot generation entries and renumber the running system as generation 1
---

# NixOS Generations

This host uses systemd-boot. Use this skill when the user wants to remove old
NixOS entries from the boot menu or reset generation numbering.

Warning: these operations delete all other generations and boot entries.
Confirm that this is what the user wants before running them.

Run the commands as root, either from `sudo -i` or by prefixing them with
`sudo` as shown.

## How it works

- A NixOS generation is the number in
  `/nix/var/nix/profiles/system-<N>-link`.
  `/nix/var/nix/profiles/system` points at the current generation.
- `/run/current-system` is the store path of the running system.
- systemd-boot entries are independent files in
  `/boot/loader/entries/nixos-*.conf`. Deleting a profile generation does not
  delete its boot entry, so stale entries can remain.
- An entry filename is the SHA-256 of that file's exact contents.
  `/boot/loader/loader.conf` selects the default entry by that filename.
- Match a boot entry to the running system by its
  `options init=<store-path>/init` line, not by its title or generation number.

## Inspect first

```bash
sudo nix-env -p /nix/var/nix/profiles/system --list-generations
readlink -f /run/current-system
sudo ls -la /boot/loader/entries
sudo bash -c 'grep -H -E "^(title|version|options)" /boot/loader/entries/nixos-*.conf'
sudo cat /boot/loader/loader.conf
sudo bootctl list --no-pager
```

## Task 1: keep only the running boot entry

```bash
current=$(readlink -f /run/current-system)
sudo bash -c '
  current="$1"
  keep=""
  for f in /boot/loader/entries/nixos-*.conf; do
    if [ -z "$keep" ] && grep -qF "init=$current/init" "$f"; then
      keep="$f"
    else
      rm -v -- "$f"
    fi
  done
  if [ -z "$keep" ]; then
    echo "No boot entry for the running system found" >&2
    exit 1
  fi
  sed -i "s|^default .*|default $(basename "$keep")|" /boot/loader/loader.conf
  echo "kept: $keep"
' _ "$current"
```

Verify:

```bash
sudo bootctl list --no-pager
```

Expect one real NixOS entry marked `(default)`. Entries marked
`(reported/absent)` come from the bootloader's EFI cache and disappear after a
reboot; they are not shown in the boot menu.

Deleting old profile generations and running `nixos-rebuild boot` also
regenerates the menu, but it creates a new generation. The direct cleanup above
is for removing orphaned entries while keeping the running generation as-is.

## Task 2: renumber the running system as generation 1

Do this only after Task 1, when the only boot entry points at the running
system. Do not run `nix-collect-garbage` between removing the links and
recreating generation 1.

```bash
current=$(readlink -f /run/current-system)
sudo bash -c 'rm -f /nix/var/nix/profiles/system /nix/var/nix/profiles/system-*-link'
sudo nix-env --profile /nix/var/nix/profiles/system --set "$current"
sudo nix-env --profile /nix/var/nix/profiles/system --list-generations
```

Expected output: `1 ... (current)`.

Now rewrite the boot entry title and version, and rename it by its new content
hash. The running store path stays the same.

```bash
current=$(readlink -f /run/current-system)
sudo bash -c '
  current="$1"
  entry=$(grep -lF "init=$current/init" /boot/loader/entries/nixos-*.conf | head -n1)
  if [ -z "$entry" ]; then
    echo "No boot entry for the running system found" >&2
    exit 1
  fi
  tmp=$(mktemp)
  sed -e "s/(Generation [0-9][0-9]* /(Generation 1 /" \
      -e "s/^version [0-9][0-9]*$/version 1/" "$entry" > "$tmp"
  hash=$(sha256sum "$tmp" | awk "{print \$1}")
  new="/boot/loader/entries/nixos-$hash.conf"
  install -m 700 "$tmp" "$new"
  if [ "$entry" != "$new" ]; then
    rm -f -- "$entry"
  fi
  rm -f -- "$tmp"
  sed -i "s|^default .*|default nixos-$hash.conf|" /boot/loader/loader.conf
  echo "new entry: nixos-$hash.conf"
' _ "$current"
```

Verify:

```bash
sudo nix-env -p /nix/var/nix/profiles/system --list-generations
sudo bootctl list --no-pager
sudo bash -c 'sha256sum /boot/loader/entries/nixos-*.conf'
```

Expected:

- generation list contains only `1 ... (current)`
- `bootctl` shows `NixOS (Generation 1 ...)` with version `1` and `(default)`
- the SHA-256 in the entry filename matches the file contents

The kernel, initrd, and init path do not change. Future rebuilds continue at
generation 2, 3, and so on.

## Keeping only the newest entry in future

`boot.loader.systemd-boot.configurationLimit` in `modules/nixos/boot.nix`
currently allows 10 entries. Set it to `1` and rebuild if the boot menu should
always contain only the newest generation.
