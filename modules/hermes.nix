{ config, pkgs, ... }:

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
}
