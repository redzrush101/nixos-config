# NixOS configuration

Single-host flake for `yassin-nixos`, a Plasma desktop with Steam, Heroic,
and a signed CachyOS kernel for Fortnite.

## Rebuild

From the repository root:

```sh
nix flake check
nixos-rebuild switch --elevate sudo --flake .#yassin-nixos
```

Update inputs with `nix flake update`. The Zsh alias `nhs` rebuilds from
any directory.

## Develop

```sh
nix fmt
nix develop
```

The dev shell includes nixd, Statix, deadnix, ShellCheck, jq, and nom.
`nix flake check` builds the host, runs the linters, and verifies the EAC
signatures. CI evaluates the host and runs the same lint check.

## Layout

| Path | Contents |
| --- | --- |
| [`hosts/yassin-nixos`](hosts/yassin-nixos) | Host configuration, disks, and hardware |
| [`modules/nixos`](modules/nixos) | System services, desktop, and gaming |
| [`modules/home`](modules/home) | User applications and shell settings |
| [`pkgs`](pkgs) | Local iLoader and MTKClient packages |

## Gaming

Steam and Heroic use the same Nix-managed GE-Proton. On a fresh Steam
profile, select **GE-Proton** under **Settings → Compatibility**.

Steam launch options can use `gamemoderun mangohud %command%`.
Keep a known-working boot generation when updating the
[signed EAC stack](modules/nixos/gaming/eac.nix).
