{ pkgs, ... }:

{
  systemd.settings.Manager.DefaultTimeoutStopSec = "15s";
  services.logind.settings.Login.KillUserProcesses = true;
  systemd.services."serial-getty@ttyMSM0".enable = false;

  fonts.packages = [ pkgs.dejavu_fonts ];

  time.timeZone = "America/Bahia";
  i18n.defaultLocale = "en_US.UTF-8";

  zramSwap = {
    enable = true;
    memoryPercent = 50;
    algorithm = "zstd";
    priority = 100;
  };

  swapDevices = [
    {
      device = "/var/lib/swapfile";
      size = 12 * 1024;
    }
  ];

  environment.systemPackages = with pkgs; [
    git
    ghostty.terminfo
    helix
    htop
  ];

  mobile.beautification.silentBoot = false;
  mobile.beautification.splash = false;
}
