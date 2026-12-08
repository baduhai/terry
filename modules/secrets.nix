{ pkgs, ... }:

{
  age.identityPaths = [
    "/etc/ssh/ssh_host_ed25519_key"
    "/home/user/.ssh/id_ed25519"
  ];

  age.secrets."hermes-env" = {
    file = ../secrets/hermes-env.age;
  };

  age.secrets."hermes-dashboard-env" = {
    file = ../secrets/hermes-dashboard-env.age;
    mode = "0400";
  };

  environment.systemPackages = [ pkgs.agenix ];
}
