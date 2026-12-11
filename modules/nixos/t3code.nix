{ config, lib, pkgs, username, llmAgentsPackages, ... }:

let
  cfg = config.services.t3code;
  serveCfg = config.services.tailscaleServe;
in
{
  options = {
    services.t3code = {
      enable = lib.mkEnableOption "T3 Code server as a NixOS-managed user service";

      package = lib.mkOption {
        type = lib.types.package;
        default = llmAgentsPackages.t3code;
        description = "Package providing the `t3` server binary. Pinned by the flake via llm-agents.";
      };

      port = lib.mkOption {
        type = lib.types.port;
        default = 3773;
        description = "HTTP/WebSocket port of the T3 server.";
      };

      lan = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Listen on LAN and tailnet (pairing-code gated), not only loopback.";
      };

      tailscaleHttpsPort = lib.mkOption {
        type = lib.types.nullOr lib.types.port;
        default = 443;
        description = "Tailnet HTTPS port exposing T3. Null disables the mapping.";
      };
    };

    services.tailscaleServe.extraMappings = lib.mkOption {
      type = lib.types.listOf (
        lib.types.submodule {
          options = {
            httpsPort = lib.mkOption { type = lib.types.port; };
            target = lib.mkOption {
              type = lib.types.str;
              example = "http://127.0.0.1:8317";
            };
          };
        }
      );
      default = [ ];
      description = "Additional Tailscale Serve HTTPS mappings applied at boot (idempotent).";
    };
  };

  config = lib.mkIf cfg.enable {
    # Replaces `t3 service install` (which downloads an unpinned runtime
    # into ~/.t3). State (pairings, providers) stays in ~/.t3/userdata.
    # Do not run `t3 service install` / `t3 up`: its ~/.config unit would
    # shadow this one.
    systemd.user.services.t3code = {
      description = "T3 Code server (NixOS-managed)";
      after = [ "network-online.target" ];
      wants = [ "network-online.target" ];
      wantedBy = [ "default.target" ];
      serviceConfig = {
        Type = "simple";
        WorkingDirectory = "%h";
        ExecStart = "${cfg.package}/bin/t3 serve --port ${toString cfg.port}${lib.optionalString cfg.lan " --lan"}";
        Environment = [ "T3CODE_HOME=/home/${username}/.t3" ];
        Restart = "always";
        RestartSec = 5;
        CPUWeight = 1000;
        IOWeight = 1000;
        MemoryLow = "1536M";
        OOMScoreAdjust = 100;
        StandardOutput = "append:/home/${username}/.t3/userdata/logs/boot-service.log";
        StandardError = "append:/home/${username}/.t3/userdata/logs/boot-service.log";
      };
    };

    # nixpkgs has no declarative `tailscale serve` option, so a oneshot
    # applies the mappings at boot. tailscaled persists them itself, so
    # re-running is a no-op when nothing drifted.
    systemd.services.tailscale-serve = {
      description = "Apply declarative Tailscale Serve HTTPS mappings";
      after = [
        "tailscaled.service"
        "network-online.target"
      ];
      wants = [ "network-online.target" ];
      wantedBy = [ "multi-user.target" ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
      };
      script =
        let
          mappings =
            lib.optional (cfg.tailscaleHttpsPort != null) {
              httpsPort = cfg.tailscaleHttpsPort;
              target = "http://127.0.0.1:${toString cfg.port}";
            }
            ++ serveCfg.extraMappings;
        in
        ''
          set -euo pipefail
          for i in $(seq 1 30); do
            if ${pkgs.tailscale}/bin/tailscale status >/dev/null 2>&1; then
              break
            fi
            sleep 2
          done
          ${lib.concatMapStringsSep "\n" (
            m: "${pkgs.tailscale}/bin/tailscale serve --https=${toString m.httpsPort} --bg ${m.target}"
          ) mappings}
        '';
    };
  };
}
