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

  # Web dashboard, reachable by any address/hostname (LAN, tailnet IP, MagicDNS)
  # and protected by the dashboard's built-in password auth (agenix secret).
  systemd.services.hermes-dashboard = {
    description = "Hermes web dashboard";
    wantedBy = [ "multi-user.target" ];
    wants = [ "network-online.target" ];
    after = [ "network-online.target" "hermes-agent.service" ];
    serviceConfig = {
      User = "hermes";
      Group = "hermes";
      WorkingDirectory = "/var/lib/hermes";
      Environment = [ "HERMES_HOME=/var/lib/hermes/.hermes" ];
      EnvironmentFile = config.age.secrets."hermes-dashboard-env".path;
      ExecStart = "${config.services.hermes-agent.package}/bin/hermes dashboard --skip-build --no-open --host 0.0.0.0 --port 9119";
      Restart = "on-failure";
      RestartSec = 5;
    };
  };
}
