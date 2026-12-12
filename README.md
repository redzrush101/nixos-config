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

## T3 Code

The [T3 Code module](modules/nixos/t3code.nix) runs the pinned server as the configured
user. Enabling it starts a loopback service on port 3773. By default the user's
systemd manager starts at boot through lingering.

```nix
services.t3code = {
  enable = true;
  user = "yassin";
  environmentLabel = "NixOS desktop";
  tailscaleServe.enable = true; # HTTPS on the tailnet at port 443
  # With pkgs in scope:
  extraPackages = [ pkgs.git pkgs.nodejs ];
  logging.level = "info";
};
```

For LAN access, set `lan = true` and open the backend port with
`openFirewall = true` if needed. Tailnet HTTPS requires an enrolled
Tailscale node with HTTPS enabled. Each Serve port has a systemd unit that
owns its route for the lifetime of the CLI session. On first activation the
unit adopts an identical background proxy if it finds one.

The service uses the account's `~/.t3` by default. Set `baseDir` for a
different state directory and `workingDirectory` for the startup directory.
Use `environmentFiles` for secrets supplied at runtime. The service user
must be able to read those files. Pair with the packaged `t3 pair` command.
For a custom data directory, pass `--base-dir` to that command as well.

```sh
systemctl --user status t3code
journalctl --user -u t3code -f
journalctl -u tailscale-serve-443
```

## Gaming

Steam and Heroic use the same Nix-managed GE-Proton. On a fresh Steam
profile, select **GE-Proton** under **Settings → Compatibility**.

Steam launch options can use `gamemoderun mangohud %command%`.
Keep a known-working boot generation when updating the
[signed EAC stack](modules/nixos/gaming/eac.nix).
