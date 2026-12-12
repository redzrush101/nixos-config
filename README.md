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

### Server defaults and managed settings

Run `t3 policy settings` to list the setting paths and defaults supported by
your installed version. T3 Code 0.1.14 lists 112 paths, covering providers
and model selection, agent permissions, projects and worktrees, Git and
pull requests, background activity, usage history, speech, appearance, MCP,
and workflows. Use the same names under `services.t3code.managedPolicy.settings`.

```nix
services.t3code.managedPolicy = {
  organization = "Personal NixOS";
  settings = {
    defaultThreadEnvMode.value = "worktree";
    branchNamePrefix.value = "t3";
    "backgroundActivity.profile".value = "battery-saver";

    enableAgentBrowserAccess = {
      value = false;
      locked = true;
    };
  };
  limits = {
    providers.allowedDrivers = [ "codex" "claudeAgent" ];
    updates.mode = "off";
  };
};
```

By default a managed setting supplies a fallback for users who have no saved
value. Set `locked = true` to enforce it across clients and project overrides.
The build validates the policy with the configured T3 Code package and
installs it at `/etc/t3code/policy.json`. T3 Code reads the policy at startup.
Use `t3 policy show` to check the running server's policy. Keep credentials
out of the policy, which is machine-wide and readable by local users.

The upstream policy limits also cover client types, T3 Connect, a permissions
ceiling, webhook tasks, telemetry, browser cookie import, preview tunneling,
worktree layout commands, provider launch settings, and update channels. The
[upstream policy guide](https://github.com/pingdotgg/t3code/blob/v0.1.14/docs/user/managed-policy.md)
describes their exact values.

### Logging, telemetry, and local customization

| Option group | Additional options |
| --- | --- |
| `logging.trace` | `file`, `minLevel`, `timing`, `maxBytes`, `maxFiles`, `batchWindowMs` |
| `observability` | `enable`, `endpoint`, `tracesUrl`, `metricsUrl`, `logsUrl`, `protocol`, `exportIntervalMs` |
| `telemetry` | `enable`, `ingestUrl`, `flushBatchSize`, `maxBufferedEvents` |
| Environment identity | `environmentLabel`, `environmentMachineKind`, `usageHostId` |

Use the `observability.endpoint` base URL for all three OTLP signals or use
full per-signal URLs. Set `T3CODE_OTLP_HEADERS` through `environmentFiles`
when the collector requires credentials. Product telemetry has its own setting
under `telemetry`.

Repository configuration uses [`t3.json`](https://github.com/pingdotgg/t3code/blob/v0.1.14/docs/user/t3-json.md)
for project actions, worktree setup and cleanup, ignored repositories, and
sparse checkout. [Keybindings](https://github.com/pingdotgg/t3code/blob/v0.1.14/docs/user/keybindings.md)
live under `userdata/keybindings.json` in the T3 Code base directory. Use
`workflowsPath` to point the server at a different workflow definitions directory.

## Gaming

Steam and Heroic use the same Nix-managed GE-Proton. On a fresh Steam
profile, select **GE-Proton** under **Settings → Compatibility**.

Steam launch options can use `gamemoderun mangohud %command%`.
Keep a known-working boot generation when updating the
[signed EAC stack](modules/nixos/gaming/eac.nix).
