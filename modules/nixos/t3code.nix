{
  config,
  lib,
  pkgs,
  username,
  llmAgentsPackages,
  ...
}:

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

      mode = lib.mkOption {
        type = lib.types.nullOr (
          lib.types.enum [
            "web"
            "desktop"
          ]
        );
        default = null;
        description = "Runtime mode. Null leaves the t3 default in place.";
      };

      host = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "Interface to bind (e.g. 127.0.0.1 or a Tailnet IP). Null lets --lan decide.";
        example = "127.0.0.1";
      };

      baseDir = lib.mkOption {
        type = lib.types.str;
        default = "/home/${username}/.t3";
        description = "T3 Code home (state, pairings, providers, logs). Equivalent to T3CODE_HOME / --base-dir.";
      };

      devUrl = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "Dev web URL to proxy/redirect to (equivalent to VITE_DEV_SERVER_URL).";
      };

      logWebsocketEvents = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = "Emit server-side logs for outbound WebSocket push traffic.";
      };

      extraArgs = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = "Extra raw arguments appended to `t3 serve`.";
        example = [ "--no-browser" ];
      };

      environment = lib.mkOption {
        type = lib.types.attrsOf lib.types.str;
        default = { };
        description = "Extra environment variables for the server process.";
        example = {
          T3CODE_PORT = "3773";
        };
      };

      openFirewall = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = "Open the server port in the NixOS firewall (physical/LAN interfaces; the tailnet interface is trusted already).";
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
    # into ~/.t3). State (pairings, providers) stays in baseDir/userdata.
    # Do not run `t3 service install` / `t3 up`: its ~/.config unit would
    # shadow this one. Any systemd knob not exposed above can still be set
    # via `systemd.user.services.t3code.serviceConfig` from another module.
    systemd.user.services.t3code = {
      description = "T3 Code server (NixOS-managed)";
      after = [ "network-online.target" ];
      wants = [ "network-online.target" ];
      wantedBy = [ "default.target" ];
      serviceConfig =
        let
          args = [
            "serve"
            "--port ${toString cfg.port}"
          ]
          ++ lib.optional cfg.lan "--lan"
          ++ lib.optional (cfg.mode != null) "--mode ${cfg.mode}"
          ++ lib.optional (cfg.host != null) "--host ${cfg.host}"
          ++ lib.optional (cfg.devUrl != null) "--dev-url ${cfg.devUrl}"
          ++ lib.optional cfg.logWebsocketEvents "--log-websocket-events"
          ++ cfg.extraArgs;
        in
        {
          Type = "simple";
          WorkingDirectory = "%h";
          ExecStart = "${cfg.package}/bin/t3 ${lib.concatStringsSep " " args}";
          Environment = [
            "T3CODE_HOME=${cfg.baseDir}"
          ]
          ++ lib.mapAttrsToList (n: v: "${n}=${v}") cfg.environment;
          Restart = "always";
          RestartSec = 5;
          CPUWeight = 1000;
          IOWeight = 1000;
          MemoryLow = "1536M";
          OOMScoreAdjust = 100;
          StandardOutput = "append:${cfg.baseDir}/userdata/logs/boot-service.log";
          StandardError = "append:${cfg.baseDir}/userdata/logs/boot-service.log";
        };
    };

    networking.firewall.allowedTCPPorts = lib.mkIf cfg.openFirewall [ cfg.port ];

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
