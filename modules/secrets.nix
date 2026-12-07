{ pkgs, ... }:

{
  age.identityPaths = [
    "/etc/ssh/ssh_host_ed25519_key"
    "/home/user/.ssh/id_ed25519"
  ];

  age.secrets."hermes-env" = {
    file = ../secrets/hermes-env.age;
  };

  environment.systemPackages = [ pkgs.agenix ];
}
