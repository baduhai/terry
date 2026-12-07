{
  networking = {
    hostName = "terry";
    networkmanager.enable = true;
  };

  services.openssh = {
    enable = true;
    settings.PasswordAuthentication = true;
  };

  services.tailscale = {
    enable = true;
    extraUpFlags = [ "--operator=user" ];
    useRoutingFeatures = "server";
  };
}
