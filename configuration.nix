{ ... }:

{
  imports = [
    ./modules/boot.nix
    ./modules/hermes.nix
    ./modules/kiosk.nix
    ./modules/network.nix
    ./modules/nix.nix
    ./modules/secrets.nix
    ./modules/system.nix
    ./modules/users.nix
  ];

  system.stateVersion = "26.11";
}
