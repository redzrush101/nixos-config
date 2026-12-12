{ config, lib, ... }:

let
  cfg = config.services.hang-debug;
in
{
  options.services.hang-debug = {
    enable = lib.mkEnableOption "long-run hang trap: lockup panics, hardware watchdog, resource history, heartbeat";
  };

  config = lib.mkIf cfg.enable {
    # A hung box that can't even log is undebuggable, so turn stalls into
    # logged panics and reboot 10s later (kernel.panic is 0 today: a panic
    # would just sit there dead). A stall means a dead box anyway when
    # nobody can reach it.
    boot.kernel.sysctl = {
      "kernel.softlockup_panic" = 1;
      "kernel.hardlockup_panic" = 1;
      "kernel.hung_task_panic" = 1;
      "kernel.hung_task_timeout_secs" = 300;
      "kernel.panic" = 10;
    };

    # iTCO hardware watchdog exists (/dev/watchdog) but nothing arms it
    # today. Armed, a fully locked CPU reboots itself; a partial death
    # (scheduler alive, display+net gone) does NOT reboot — which itself
    # tells us which kind of hang it is.
    systemd = {
      settings.Manager.RuntimeWatchdogSec = "30s";

      # 30s heartbeat: timestamp + load + temps. The last line still present
      # after a death is the exact death window.
      services.hang-heartbeat = {
        description = "Record liveness heartbeat for hang forensics";
        serviceConfig.Type = "oneshot";
        script = ''
          mkdir -p /var/lib/hang-debug
          {
            date -u +%FT%TZ
            cat /proc/loadavg
            cat /sys/class/thermal/thermal_zone*/temp 2>/dev/null | tr '\n' ' '
            echo
          } >> /var/lib/hang-debug/heartbeat.log
        '';
      };
      timers.hang-heartbeat = {
        description = "Liveness heartbeat every 30s";
        wantedBy = [ "timers.target" ];
        timerConfig = {
          OnBootSec = "1min";
          OnUnitActiveSec = "30s";
        };
      };
    };

    # CPU/mem/IO history (sar files under /var/log/sa) for the days
    # leading up to the next hang.
    services.sysstat.enable = true;
  };
}
