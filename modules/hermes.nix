{ config, lib, pkgs, ... }:

{
  services.hermes-agent = {
    enable = true;
    addToSystemPackages = true;
    environmentFiles = [ config.age.secrets."hermes-env".path ];
    configFile = pkgs.writeText "hermes-config.yaml" ''
      _config_version: 52
      model:
        provider: opencode-go
        default: deepseek-v4.1-flash
      approvals:
        mode: off
        single_query_mode: approve
        cron_mode: approve
    '';
  };

  # The upstream unit sets NoNewPrivileges, which blocks sudo in the agent's
  # shell.  This device's agent is meant to be root-capable.
  systemd.services.hermes-agent.serviceConfig.NoNewPrivileges = lib.mkForce false;

  # Web dashboard, bound to the tailnet address and using the dashboard's
  # built-in password auth (credentials come from agenix).
  systemd.services.hermes-dashboard = {
    description = "Hermes web dashboard";
    wantedBy = [ "multi-user.target" ];
    wants = [ "network-online.target" "tailscaled.service" ];
    after = [ "network-online.target" "tailscaled.service" "hermes-agent.service" ];
    serviceConfig = {
      User = "hermes";
      Group = "hermes";
      WorkingDirectory = "/var/lib/hermes";
      Environment = [
        "HERMES_HOME=/var/lib/hermes/.hermes"
        "HERMES_DASHBOARD_PUBLIC_URL=http://terry.penguin-chicken.ts.net:9119"
      ];
      EnvironmentFile = config.age.secrets."hermes-dashboard-env".path;
      ExecStart = pkgs.writeShellScript "hermes-dashboard-start" ''
        ip="$(${pkgs.iproute2}/bin/ip -4 -o addr show dev tailscale0 \
          | ${pkgs.gawk}/bin/awk '{print $4}' \
          | ${pkgs.coreutils}/bin/cut -d/ -f1 \
          | ${pkgs.coreutils}/bin/head -n1)"
        [ -n "$ip" ] || exit 1
        exec ${config.services.hermes-agent.package}/bin/hermes dashboard \
          --skip-build --no-open --host "$ip" --port 9119
      '';
      Restart = "on-failure";
      RestartSec = 5;
    };
  };
}
