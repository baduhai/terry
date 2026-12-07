let
  footConfig = builtins.toFile "foot.ini" ''
    [colors]
    background=000000
  '';

  btopConfig = builtins.toFile "btop.conf" ''
    net_iface = "enu1c2"
    net_auto = False
    update_ms = 500
  '';
in
{ pkgs, ... }:

{
  services.cage = {
    enable = true;
    user = "user";
    program = pkgs.writeShellScript "cage-btop" ''
      ${pkgs.wlr-randr}/bin/wlr-randr --output DSI-1 --transform 90 || true
      exec ${pkgs.foot}/bin/foot -F -c ${footConfig} -f "monospace:size=24" ${pkgs.btop}/bin/btop -c ${btopConfig}
    '';
  };

  # The panel comes up blank after the bootloader; wake it before cage starts.
  systemd.services.display-wake = {
    wantedBy = [ "multi-user.target" "graphical.target" ];
    after = [ "systemd-udevd.service" ];
    before = [ "cage-tty1.service" ];
    serviceConfig.Type = "oneshot";
    script = ''
      M=${pkgs.libdrm.bin}/bin/modetest
      for _ in $(seq 1 50); do
        [ -e /dev/dri/card0 ] && break
        sleep 0.2
      done
      C=$($M -M msm -c 2>/dev/null | ${pkgs.gawk}/bin/awk '/DSI-1/ {print $1; exit}')
      R=$($M -M msm -p 2>/dev/null | ${pkgs.gawk}/bin/awk '/^[0-9]+[[:space:]]/ {print $1; exit}')
      if [ -n "$C" ] && [ -n "$R" ]; then
        $M -M msm -w "$C:DPMS:3" || true
        sleep 1
        $M -M msm -w "$C:DPMS:0" || true
        sleep 1
        $M -M msm -s "$C@$R:1080x2400" || true
      fi
    '';
  };

  systemd.services.cage-tty1.after = [ "display-wake.service" ];
  systemd.services.cage-tty1.wants = [ "display-wake.service" ];
  systemd.services.cage-tty1.serviceConfig = {
    Restart = "always";
    RestartSec = 3;
  };

  # tty1 belongs to cage: keep getty/autovt off it.
  systemd.services."getty@tty1".enable = false;
  systemd.services."autovt@tty1".enable = false;
  services.logind.settings.Login.NAutoVTs = 0;

  # Short power press toggles the backlight only.
  services.logind.settings.Login.HandlePowerKey = "ignore";

  systemd.services.touch-block = {
    serviceConfig = {
      Type = "simple";
      Restart = "always";
      RestartSec = 1;
    };
    path = with pkgs; [ coreutils evtest ];
    script = ''
      NAME=NVTCapacitiveTouchScreen
      DEV=
      for _ in $(seq 1 50); do
        for f in /sys/class/input/event*/device/name; do
          if [ "$(cat "$f" 2>/dev/null)" = "$NAME" ]; then
            EV=''${f%/device/name}
            DEV=/dev/input/''${EV##*/}
            break
          fi
        done
        [ -n "$DEV" ] && break
        sleep 0.2
      done
      [ -n "$DEV" ] || exit 1
      exec evtest --grab "$DEV" > /dev/null
    '';
  };

  systemd.services.power-toggle = {
    wantedBy = [ "multi-user.target" ];
    after = [ "systemd-udev-settle.service" ];
    path = with pkgs; [ coreutils libinput systemd ];
    serviceConfig = {
      Type = "simple";
      Restart = "always";
      RestartSec = 2;
    };
    script = ''
      KEY=/dev/input/by-path/platform-c440000.spmi-platform-c440000.spmi:pmic@0:pon@800:pwrkey-event
      B=/sys/class/backlight/backlight
      SAVED=/run/power-toggle-brightness

      for _ in $(seq 1 50); do
        [ -e "$KEY" ] && break
        sleep 0.2
      done

      systemctl stop touch-block.service 2>/dev/null || true

      toggle() {
        cur=$(cat "$B/brightness")
        if [ "$cur" -gt 0 ]; then
          echo "$cur" > "$SAVED"
          systemctl start touch-block.service
          echo 0 > "$B/brightness"
        else
          saved=$(cat "$SAVED" 2>/dev/null || cat "$B/max_brightness")
          echo "$saved" > "$B/brightness"
          systemctl stop touch-block.service
        fi
      }

      stdbuf -oL libinput debug-events --device "$KEY" |
        while IFS= read -r line; do
          case "$line" in
            *KEY_POWER*pressed*) toggle ;;
          esac
        done
    '';
  };
}
