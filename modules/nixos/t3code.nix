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
  optionalOption =
    type: description:
    mkOption {
      type = types.nullOr type;
      default = null;
      inherit description;
    };
  logLevelType = types.enum [
    "all"
    "trace"
    "debug"
    "info"
    "warn"
    "error"
    "fatal"
    "none"
  ];
  renderLevel = lib.mapNullable lib.strings.toSentenceCase;
  renderBool = lib.mapNullable lib.boolToString;
  renderInt = lib.mapNullable toString;

  jsonFormat = pkgs.formats.json { };
  policy = cfg.managedPolicy;
  policyFile =
    let
      document = jsonFormat.generate "t3code-policy-input.json" (
        {
          schemaVersion = 1;
          inherit (policy) organization settings limits;
        }
        // lib.optionalAttrs (policy.supportUrl != null) { inherit (policy) supportUrl; }
      );
    in
    pkgs.runCommand "t3code-policy.json" { nativeBuildInputs = [ cfg.package ]; } ''
      export HOME="$TMPDIR"
      t3 policy check ${document}
      cp ${document} "$out"
    '';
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

      environmentMachineKind = optionalOption (types.enum [
        "server"
        "cloud"
        "linux"
        "desktop"
        "laptop"
        "mac-mini"
        "mac-studio"
      ]) "Overrides the server's detected machine kind for display in clients.";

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

      telemetry = {
        enable = optionalOption types.bool "Override the product telemetry preference. Null uses the saved preference.";
        ingestUrl = optionalOption types.nonEmptyStr ''
          Product telemetry ingest URL. Set the corresponding `T3CODE_TELEMETRY_KEY` in an
          environment file when changing collectors.
        '';
        flushBatchSize = optionalOption types.ints.positive "Maximum product telemetry events per send. Upstream default is 20.";
        maxBufferedEvents = optionalOption types.ints.positive "Maximum queued product telemetry events. Upstream default is 1000.";
      };

      usageHostId = optionalOption types.nonEmptyStr ''
        Override the stable host identifier used to group usage records. Null uses
        T3 Code's persisted identifier.
      '';

      observability = {
        enable = optionalOption types.bool ''
          Enable or disable OpenTelemetry exporters. Null leaves the SDK setting to
          the environment. Enabling still requires a collector endpoint.
        '';
        endpoint = optionalOption types.nonEmptyStr ''
          Base OTLP HTTP collector URL for all three signals. The SDK appends
          the signal paths, such as `/v1/traces`.
        '';
        tracesUrl = optionalOption types.nonEmptyStr "Full OTLP traces URL, including its signal path.";
        metricsUrl = optionalOption types.nonEmptyStr "Full OTLP metrics URL, including its signal path.";
        logsUrl = optionalOption types.nonEmptyStr "Full OTLP logs URL, including its signal path.";
        protocol = optionalOption (types.enum [
          "http/json"
          "http/protobuf"
        ]) "OTLP HTTP serialization protocol.";
        exportIntervalMs = optionalOption types.ints.positive "OTLP export interval in milliseconds. Upstream default is 10000.";
      };

      logging = {
        level = optionalOption logLevelType "Minimum server log level. Null keeps the upstream default.";
        websocketEvents = optionalOption types.bool "Log outbound WebSocket events. Null keeps the upstream default.";

        trace = {
          file = optionalOption absolutePath "Path to the local JSONL trace log. Null uses T3 Code's default file.";
          minLevel = optionalOption logLevelType "Minimum level written to the local trace log. Upstream default is info.";
          timing = optionalOption types.bool "Record timing spans in traces.";
          maxBytes = optionalOption types.ints.positive "Rotate the trace file at this many bytes. Upstream default is 10 MiB.";
          maxFiles = optionalOption types.ints.positive "Number of trace files to retain. Upstream default is 10.";
          batchWindowMs = optionalOption types.ints.positive "Trace write batching window in milliseconds. Upstream default is 1000.";
        };
      };

      managedPolicy = mkOption {
        default = null;
        description = ''
          Machine-wide T3 Code policy. When set, the selected package validates
          the generated policy during the Nix build. The policy applies to all
          T3 Code processes on this machine and is readable by local users.
          Keep credentials in a runtime environment file or a T3 Code secret provider.
        '';
        type = types.nullOr (
          types.submodule {
            options = {
              organization = mkOption {
                type = types.nonEmptyStr;
                description = "Organization or owner shown alongside managed settings in the client.";
              };
              supportUrl = optionalOption types.nonEmptyStr "Support URL shown to users of this policy.";
              settings = mkOption {
                default = { };
                description = ''
                  Defaults and locks keyed by an upstream server setting path.
                  Use {command}`t3 policy settings` to discover paths and defaults.
                '';
                example = {
                  defaultRuntimeMode.value = "approval-required";
                  enableAgentBrowserAccess = {
                    value = false;
                    locked = true;
                  };
                };
                type = types.attrsOf (
                  types.submodule {
                    options = {
                      value = mkOption {
                        inherit (jsonFormat) type;
                        description = "JSON-compatible value for the selected T3 Code setting.";
                      };
                      locked = mkEnableOption "enforcing the value across users and project overrides";
                    };
                  }
                );
              };
              limits = mkOption {
                type = types.attrsOf jsonFormat.type;
                default = { };
                example = {
                  maxRuntimeMode = "auto-accept-edits";
                  clients = [
                    "local-browser"
                    "remote"
                  ];
                  providers.allowedDrivers = [
                    "codex"
                    "claudeAgent"
                  ];
                  updates.mode = "off";
                };
                description = ''
                  Upstream policy limits for permissions, clients, providers,
                  remote access, product telemetry, browser capabilities, and updates.
                  Keys and values are validated by the selected T3 Code package.
                '';
              };
            };
          }
        );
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

      environment.etc."t3code/policy.json" = mkIf (policy != null) {
        source = policyFile;
      };

      systemd.user.services.t3code = {
        description = "T3 Code server";
        wantedBy = [ "default.target" ];
        enableDefaultPath = false;
        restartTriggers = lib.optional (policy != null) policyFile;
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
            T3CODE_LOG_LEVEL = renderLevel cfg.logging.level;
            T3CODE_LOG_WS_EVENTS = renderBool cfg.logging.websocketEvents;
            T3CODE_TRACE_FILE = cfg.logging.trace.file;
            T3CODE_TRACE_MIN_LEVEL = renderLevel cfg.logging.trace.minLevel;
            T3CODE_TRACE_TIMING_ENABLED = renderBool cfg.logging.trace.timing;
            T3CODE_TRACE_MAX_BYTES = renderInt cfg.logging.trace.maxBytes;
            T3CODE_TRACE_MAX_FILES = renderInt cfg.logging.trace.maxFiles;
            T3CODE_TRACE_BATCH_WINDOW_MS = renderInt cfg.logging.trace.batchWindowMs;
            T3CODE_TELEMETRY_ENABLED = renderBool cfg.telemetry.enable;
            T3CODE_TELEMETRY_HOST = cfg.telemetry.ingestUrl;
            T3CODE_TELEMETRY_FLUSH_BATCH_SIZE = renderInt cfg.telemetry.flushBatchSize;
            T3CODE_TELEMETRY_MAX_BUFFERED_EVENTS = renderInt cfg.telemetry.maxBufferedEvents;
            T3CODE_HOST_ID = cfg.usageHostId;
            T3CODE_OTEL_SDK_DISABLED = lib.mapNullable (
              enabled: lib.boolToString (!enabled)
            ) cfg.observability.enable;
            OTEL_EXPORTER_OTLP_ENDPOINT = cfg.observability.endpoint;
            OTEL_EXPORTER_OTLP_PROTOCOL = cfg.observability.protocol;
            T3CODE_OTLP_PROTOCOL = cfg.observability.protocol;
            T3CODE_OTLP_TRACES_URL = cfg.observability.tracesUrl;
            T3CODE_OTLP_METRICS_URL = cfg.observability.metricsUrl;
            T3CODE_OTLP_LOGS_URL = cfg.observability.logsUrl;
            T3CODE_OTLP_EXPORT_INTERVAL_MS = renderInt cfg.observability.exportIntervalMs;
            T3CODE_AUTO_BOOTSTRAP_PROJECT_FROM_CWD = renderBool cfg.autoBootstrapProject;
            T3CODE_ENVIRONMENT_LABEL = cfg.environmentLabel;
            T3CODE_ENVIRONMENT_MACHINE_KIND = cfg.environmentMachineKind;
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
