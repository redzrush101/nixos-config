{
  config,
  lib,
  pkgs,
  utils,
  username,
  llmAgentsPackages,
  ...
}:

let
  inherit (lib)
    mkEnableOption
    mkIf
    mkMerge
    mkOption
    types
    ;

  cfg = config.services.t3code;
  portType = types.ints.between 1 65535;
  absolutePath = types.strMatching "/[^\n\r]*";
  escapeSpecifiers = lib.replaceStrings [ "%" ] [ "%%" ];
  home = config.users.users.${cfg.user}.home or "/home/${cfg.user}";
  host = if cfg.host == null && !cfg.lan then "127.0.0.1" else cfg.host;

  serverArgs = [
    "${cfg.package}/bin/t3"
    "serve"
    "--port"
    (toString cfg.port)
    "--base-dir"
    cfg.baseDir
    "--no-browser"
  ]
  ++ lib.optionals (host != null) [
    "--host"
    host
  ]
  ++ lib.optionals (cfg.mode != null) [
    "--mode"
    cfg.mode
  ]
  ++ lib.optionals (cfg.devUrl != null) [
    "--dev-url"
    cfg.devUrl
  ]
  ++ cfg.extraArgs;
  startCommand =
    if cfg.extraPackages == [ ] then
      serverArgs
    else
      [
        (pkgs.writeShellScript "t3code-start" ''
          export PATH=${lib.escapeShellArg (lib.makeBinPath cfg.extraPackages)}:"$PATH"
          exec ${lib.escapeShellArgs serverArgs}
        '')
      ];

  proxyHost =
    if
      host == null
      || lib.elem host [
        "0.0.0.0"
        "localhost"
      ]
    then
      "127.0.0.1"
    else if host == "::" then
      "[::1]"
    else if lib.hasInfix ":" host then
      "[${host}]"
    else
      host;

  mappings =
    lib.optional (cfg.enable && cfg.tailscaleServe.enable) {
      httpsPort = cfg.tailscaleServe.port;
      target = "http://${proxyHost}:${toString cfg.port}";
    }
    ++ config.services.tailscaleServe.extraMappings;

  tailBin = lib.getExe config.services.tailscale.package;
  jq = lib.getExe pkgs.jq;

  serveUnit =
    { httpsPort, target }:
    let
      port = toString httpsPort;
      args = [
        tailBin
        "serve"
        "--https=${port}"
        "--set-path=/"
      ];
    in
    lib.nameValuePair "tailscale-serve-${port}" {
      description = "Tailscale Serve HTTPS on port ${port}";
      after = [
        "tailscaled.service"
        "tailscaled-autoconnect.service"
      ];
      bindsTo = [ "tailscaled.service" ];
      wantedBy = [
        "multi-user.target"
        "tailscaled.service"
      ];

      # Adopt only an identical legacy background listener. Foreground listeners
      # follow the CLI session and disappear when the service stops.
      preStart = ''
        node=$(${tailBin} status --json | ${jq} -er '
          select(.BackendState == "Running") | .Self.DNSName | rtrimstr(".")
        ')
        status=$(${tailBin} serve status --json)
        binding="$node:${port}"
        action=$(${jq} -er --arg port ${port} --arg binding "$binding" --arg target ${lib.escapeShellArg target} '
          if any(.Foreground[]?; .TCP[$port] != null) then "occupied"
          elif .TCP[$port] == null then "available"
          elif .TCP[$port] == {"HTTPS": true}
            and .AllowFunnel[$binding] != true
            and .Web[$binding].Handlers == {"/": {"Proxy": $target}}
          then "adopt"
          else "occupied"
          end
        ' <<< "$status")
        case "$action" in
          adopt)
            ${lib.escapeShellArgs (
              args
              ++ [
                "--bg"
                "off"
              ]
            )}
            ;;
          occupied)
            echo "Tailscale Serve port ${port} already has a different listener" >&2
            exit 1
            ;;
        esac
      '';
      serviceConfig = {
        Type = "exec";
        ExecStart = utils.escapeSystemdExecArgs (
          args
          ++ [
            "--yes"
            "--"
            target
          ]
        );
        Restart = "always";
        RestartSec = "10s";
        TimeoutStartSec = "30s";
      };
    };
in
{
  imports = [
    (lib.mkChangedOptionModule
      [ "services" "t3code" "tailscaleHttpsPort" ]
      [ "services" "t3code" "tailscaleServe" ]
      (
        old:
        let
          port = old.services.t3code.tailscaleHttpsPort;
        in
        {
          enable = port != null;
        }
        // lib.optionalAttrs (port != null) { inherit port; }
      )
    )
    (lib.mkRenamedOptionModule
      [ "services" "t3code" "logWebsocketEvents" ]
      [ "services" "t3code" "logging" "websocketEvents" ]
    )
  ];

  options = {
    services.t3code = {
      enable = mkEnableOption "the T3 Code server as a systemd user service";

      package = mkOption {
        type = types.package;
        default = llmAgentsPackages.t3code;
        defaultText = lib.literalExpression "llmAgentsPackages.t3code";
        description = "Package providing the pinned {command}`t3` executable.";
      };

      user = mkOption {
        type = types.str;
        default = username;
        defaultText = lib.literalExpression "username";
        description = "Existing normal user whose systemd manager runs T3 Code and whose credentials it uses.";
      };

      startAtBoot = mkOption {
        type = types.bool;
        default = true;
        description = ''
          Enable lingering for the service user so their systemd manager starts at boot
          and stays running after logout. When false, leave lingering to logind or the user configuration.
        '';
      };

      baseDir = mkOption {
        type = absolutePath;
        default = "${home}/.t3";
        defaultText = lib.literalMD "The service user's home directory with `/.t3` appended.";
        description = "Writable T3 Code home directory. Pairings, settings, and runtime state live under `userdata`.";
      };

      workingDirectory = mkOption {
        type = absolutePath;
        default = home;
        defaultText = lib.literalMD "The service user's home directory.";
        description = "Initial working directory for the T3 Code service.";
      };

      port = mkOption {
        type = portType;
        default = 3773;
        description = "Local HTTP and WebSocket port.";
      };

      host = mkOption {
        type = types.nullOr types.str;
        default = null;
        example = "127.0.0.1";
        description = ''
          Explicit bind address or hostname. Null binds to IPv4 loopback by
          default, or lets T3 Code select the address when {option}`services.t3code.lan` is enabled.
          Specify IPv6 addresses without brackets.
        '';
      };

      lan = mkEnableOption "T3 Code's private-network listening mode";

      openFirewall = mkEnableOption "opening the backend port in the NixOS firewall";

      mode = mkOption {
        type = types.nullOr (
          types.enum [
            "web"
            "desktop"
          ]
        );
        default = null;
        description = "T3 Code runtime mode. Null uses the upstream default.";
      };

      devUrl = mkOption {
        type = types.nullOr types.str;
        default = null;
        example = "http://localhost:5173";
        description = "Development web server URL to use in place of the packaged frontend.";
      };

      devAllowedOrigins = mkOption {
        type = types.listOf types.str;
        default = [ ];
        example = [ "http://localhost:5173" ];
        description = "Additional allowed development origins.";
      };

      environmentLabel = mkOption {
        type = types.nullOr types.str;
        default = null;
        example = "NixOS laptop";
        description = "Display name for this T3 Code environment. Null lets the server derive its name.";
      };

      autoBootstrapProject = mkOption {
        type = types.nullOr types.bool;
        default = null;
        description = "Whether to bootstrap a project from the working directory. Null keeps the upstream default.";
      };

      terminalShell = mkOption {
        type = types.nullOr absolutePath;
        default = null;
        example = lib.literalExpression "lib.getExe pkgs.zsh";
        description = "Executable to use for T3 Code terminals. Null uses the user's normal shell.";
      };

      workflowsPath = mkOption {
        type = types.nullOr absolutePath;
        default = null;
        description = "Override the runtime path T3 Code uses for workflow definitions.";
      };

      extraPackages = mkOption {
        type = types.listOf types.package;
        default = [ ];
        example = lib.literalExpression "[ pkgs.git pkgs.nodejs ]";
        description = "Additional executables available on the service PATH for providers and tools.";
      };

      extraArgs = mkOption {
        type = types.listOf types.str;
        default = [ ];
        description = "Additional arguments to {command}`t3 serve`. Pass each argument as a separate list element.";
      };

      environment = mkOption {
        type = types.attrsOf types.str;
        default = { };
        description = "Extra non-secret environment variables. Values are written to the Nix store.";
      };

      environmentFiles = mkOption {
        type = types.listOf absolutePath;
        default = [ ];
        example = [ "/run/secrets/t3code.env" ];
        description = "Runtime systemd environment files. Files must be readable by the service user.";
      };

      telemetry.enable = mkOption {
        type = types.nullOr types.bool;
        default = null;
        description = "Override the server telemetry preference. Null lets T3 Code use its saved preference.";
      };

      logging = {
        level = mkOption {
          type = types.nullOr (
            types.enum [
              "all"
              "trace"
              "debug"
              "info"
              "warn"
              "error"
              "fatal"
              "none"
            ]
          );
          default = null;
          description = "Minimum server log level. Null keeps the upstream default.";
        };

        websocketEvents = mkOption {
          type = types.nullOr types.bool;
          default = null;
          description = "Log outbound WebSocket events. Null keeps the upstream default.";
        };
      };

      tailscaleServe = {
        enable = mkEnableOption "publishing T3 Code over Tailscale Serve HTTPS";

        port = mkOption {
          type = portType;
          default = 443;
          example = 8443;
          description = "Tailnet HTTPS port. The backend still listens on {option}`services.t3code.port`.";
        };
      };
    };

    services.tailscaleServe.extraMappings = mkOption {
      type = types.listOf (
        types.submodule {
          options = {
            httpsPort = mkOption {
              type = portType;
              description = "Tailnet HTTPS port for this mapping.";
            };
            target = mkOption {
              type = types.nonEmptyStr;
              example = "http://127.0.0.1:8080";
              description = "Target accepted by {command}`tailscale serve`.";
            };
          };
        }
      );
      default = [ ];
      description = "Additional foreground Tailscale HTTPS mappings, each serving the root path on its own port.";
    };
  };

  config = mkMerge [
    (mkIf cfg.enable {
      assertions = [
        {
          assertion = config.users.users.${cfg.user}.isNormalUser or false;
          message = "services.t3code.user must name an existing normal NixOS user.";
        }
        {
          assertion = !cfg.startAtBoot || (config.users.users.${cfg.user}.linger or false) == true;
          message = "services.t3code.startAtBoot requires lingering for services.t3code.user.";
        }
        {
          assertion = cfg.host == null || (cfg.host != "" && !lib.hasPrefix "[" cfg.host);
          message = "services.t3code.host must be a non-empty hostname or IP address without brackets.";
        }
      ];

      users.users = lib.optionalAttrs cfg.startAtBoot {
        ${cfg.user}.linger = lib.mkDefault true;
      };

      systemd.user.services.t3code = {
        description = "T3 Code server";
        wantedBy = [ "default.target" ];
        enableDefaultPath = false;
        unitConfig = {
          ConditionUser = cfg.user;
          StartLimitIntervalSec = 300;
          StartLimitBurst = 5;
        };
        environment = lib.mapAttrs (_: escapeSpecifiers) (
          cfg.environment
          // {
            T3CODE_HOME = cfg.baseDir;
            T3CODE_LAN = lib.boolToString cfg.lan;
            T3CODE_TAILSCALE_SERVE = "false";
          }
          // lib.filterAttrs (_: value: value != null) {
            T3CODE_LOG_LEVEL = lib.mapNullable lib.strings.toSentenceCase cfg.logging.level;
            T3CODE_LOG_WS_EVENTS = lib.mapNullable lib.boolToString cfg.logging.websocketEvents;
            T3CODE_TELEMETRY_ENABLED = lib.mapNullable lib.boolToString cfg.telemetry.enable;
            T3CODE_AUTO_BOOTSTRAP_PROJECT_FROM_CWD = lib.mapNullable lib.boolToString cfg.autoBootstrapProject;
            T3CODE_ENVIRONMENT_LABEL = cfg.environmentLabel;
            T3CODE_TERMINAL_SHELL = cfg.terminalShell;
            T3CODE_WORKFLOWS = cfg.workflowsPath;
            T3CODE_DEV_ALLOWED_ORIGINS =
              if cfg.devAllowedOrigins == [ ] then null else lib.concatStringsSep "," cfg.devAllowedOrigins;
          }
        );

        serviceConfig = {
          Type = "exec";
          WorkingDirectory = escapeSpecifiers cfg.workingDirectory;
          ExecStart = utils.escapeSystemdExecArgs startCommand;
          EnvironmentFile = map escapeSpecifiers cfg.environmentFiles;
          Restart = "always";
          RestartSec = "5s";
          KillMode = "mixed";
          OOMPolicy = "continue";
          CPUWeight = lib.mkDefault 1000;
          IOWeight = lib.mkDefault 1000;
          MemoryLow = lib.mkDefault "1536M";
          OOMScoreAdjust = lib.mkDefault 100;
        };
      };

      networking.firewall.allowedTCPPorts = lib.mkIf cfg.openFirewall [ cfg.port ];
    })

    (mkIf (mappings != [ ]) {
      assertions = [
        {
          assertion = config.services.tailscale.enable;
          message = "Tailscale Serve mappings require services.tailscale.enable.";
        }
        {
          assertion = lib.allUnique (map (mapping: mapping.httpsPort) mappings);
          message = "Each declarative Tailscale Serve HTTPS mapping must use a distinct port.";
        }
      ];

      systemd.services = lib.listToAttrs (map serveUnit mappings);
    })
  ];
}
