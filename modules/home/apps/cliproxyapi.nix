{
  config,
  lib,
  pkgs,
  llmAgentsPackages,
  ...
}:

let
  cfg = config.services.cli-proxy-api;
  authDir = ".cli-proxy-api";

  # Best-practice single-session layout, derived from upstream
  # config.example.yaml and https://help.router-for.me/configuration/options.html
  #
  # Single session = one local user, typically one credential per provider.
  # Caching strategy:
  # - routing.strategy "fill-first": stay on the first healthy credential so
  #   upstream prompt/KV caches stay warm instead of being spread across
  #   credentials by round-robin.
  # - routing.session-affinity: pin each client session (plus its subagents)
  #   to one credential; rebind only on quota/auth errors, never on transient
  #   failures, so a hiccup does not bounce you off a warm cache.
  # - server.kv-store: persistent bbolt cache for thought signatures (7-day
  #   TTL) with write coalescing tuned for a single box.
  # - client.codex.web-search-result-cache: keep replayed web_search_call
  #   results inside the session instead of re-fetching them.
  settings = {
    config-version = 8;

    models = {
      catalog = "";
      codex-catalog = "";
      devin-catalog = "";
    };

    server = {
      server-id = cfg.serverId;
      host = cfg.host;
      port = cfg.port;
      max-request-body-bytes = 0;
      response-compression = {
        enabled = true;
        min-bytes = 1024;
      };
      github-token = "";
      trusted-proxies = [ ];
      shutdown-timeout = 10;
      tls = {
        enable = false;
        cert = "";
        key = "";
      };
      commercial-mode = false;
      discovery.enabled = false;
      kv-store = {
        disabled = false;
        path = "";
        thought-signature-ttl = "168h";
        sync-mode = "batch";
        sync-interval = "5s";
        ttl-refresh-threshold = 0.5;
      };
    };

    management = {
      allow-remote = false;
      secret-key = cfg.managementKey;
      disable-control-panel = false;
      panel-github-repository = "https://github.com/router-for-me/Cli-Proxy-API-Management-Center";
    };

    access.api-keys = [ cfg.clientApiKey ];

    routing = {
      strategy = "fill-first";
      session-affinity = true;
      session-affinity-ttl = "24h";
      session-affinity-subagents = true;
      session-affinity-rebind-on = "quota";
      force-model-prefix = false;
      retry = {
        request-retry = 3;
        max-retry-credentials = 0;
        max-retry-interval = 30;
      };
      cooldown = {
        disable-cooling = false;
        save-cooldown-status = true;
        transient-error-cooldown-seconds = 0;
      };
    };

    requests = {
      proxy-url = "";
      tls-handshake-timeout-seconds = 10;
      passthrough-headers = false;
      nonstream-keepalive-interval = 15;
      streaming = {
        keepalive-seconds = 15;
        bootstrap-retries = 1;
        send-keepalive-before-ft = false;
      };
    };

    client = {
      codex = {
        enable-apply-patch = true;
        optimize-multi-agent-v2 = true;
        web-search-result-cache = {
          enabled = true;
          ttl = "24h";
          limit = 1024;
        };
      };
      claude.show-codex-commentary = false;
    };

    upstream = {
      codex = {
        response-steering = false;
        upstream-request-compression = false;
        upstream-request-compression-min-bytes = 1024;
        websocket-compression = true;
        disable-codex-cloaking = false;
        stream-bootstrap-buffering = false;
        stream-bootstrap-timeout = "0";
        orphan-delegation-compatibility = false;
        model-level-cooling = true;
      };
      claude = {
        model-level-cooling = true;
        tool-search = false;
        server-side-fallback = false;
        session-date-pin-days = 7;
        disable-claude-cloak-mode = false;
        disable-cloaking-model-list = false;
      };
      xai.inject-x-search = false;
    };

    oauth = {
      auth-dir = "~/.cli-proxy-api";
      providers = {
        codex.live-media-relay.enabled = false;
        antigravity = {
          antigravity-credits = true;
          signature-cache-enabled = true;
          signature-bypass-strict = false;
        };
      };
    };

    multimedia = {
      disable-image-generation = false;
      video-result-auth-cache-ttl = "3h";
    };

    observability = {
      logs = {
        debug = false;
        logging-to-file = false;
        logs-max-total-size-mb = 0;
        error-logs-max-files = 10;
        request-log = false;
      };
      usage = {
        usage-statistics-enabled = true;
        redis-usage-queue-retention-seconds = 60;
      };
      pprof = {
        enable = false;
        addr = "127.0.0.1:8316";
      };
    };
  };
in
{
  options.services.cli-proxy-api = {
    enable = lib.mkEnableOption "CLIProxyAPI local AI gateway (single-session, cache-optimized)";

    package = lib.mkOption {
      type = lib.types.package;
      default = llmAgentsPackages.cli-proxy-api;
      description = "CLIProxyAPI package to run.";
    };

    host = lib.mkOption {
      type = lib.types.str;
      default = "127.0.0.1";
      description = "Bind address. 127.0.0.1 keeps the proxy local-only.";
    };

    port = lib.mkOption {
      type = lib.types.port;
      default = 8317;
      description = "Port the proxy listens on.";
    };

    clientApiKey = lib.mkOption {
      type = lib.types.str;
      default = "sk-local-change-me";
      description = ''
        Client-facing API key your agents (opencode, codex, Claude Code) send
        to the proxy. Rotate it by overriding this option in a gitignored file;
        localhost-only binding plus management.allow-remote = false keeps the
        default usable on a single-user box.
      '';
    };

    managementKey = lib.mkOption {
      type = lib.types.str;
      default = "change-me-management-key";
      description = ''
        Key for the localhost management API / control panel. Plaintext here
        is hashed in memory on startup. Override in a gitignored file.
      '';
    };

    serverId = lib.mkOption {
      type = lib.types.str;
      default = "9c86bff3-e70c-404e-a8d1-d44ec7c861aa";
      description = ''
        Stable deployment ID. The generated config.yaml is a read-only store
        symlink, so an empty server-id would be regenerated on every restart;
        pinning it keeps the deployment identity stable.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    home.file."${authDir}/config.yaml".source =
      (pkgs.formats.yaml { }).generate "cli-proxy-api-config.yaml"
        settings;

    # The binary defaults to ./config.yaml in the current directory, so point
    # every interactive invocation at the declarative config. (The systemd
    # service passes --config explicitly and is unaffected.)
    programs.zsh.shellAliases.cli-proxy-api = "cli-proxy-api --config ${config.home.homeDirectory}/${authDir}/config.yaml";

    systemd.user.services.cli-proxy-api = {
      Unit = {
        Description = "CLIProxyAPI local AI gateway (single-session, cache-optimized)";
        After = [ "network-online.target" ];
        Wants = [ "network-online.target" ];
      };
      Install.WantedBy = [ "default.target" ];
      Service = {
        ExecStart = "${lib.getExe cfg.package} --config ${config.home.homeDirectory}/${authDir}/config.yaml --local-model";
        Restart = "on-failure";
        RestartSec = 3;
      };
    };
  };
}
