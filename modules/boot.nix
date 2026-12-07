{ config, lib, pkgs, ... }:

let
  flashBoot = pkgs.writeShellScriptBin "flash-boot" ''
    set -euo pipefail
    export PATH="${pkgs.coreutils}/bin:${pkgs.util-linux}/bin:${pkgs.diffutils}/bin"

    IMG="''${1:-/var/lib/boot-image/boot.img}"
    DEV=/dev/disk/by-partlabel/boot
    BACKUP=/var/lib/boot-good.img

    [ -r "$IMG" ] || { echo "cannot read $IMG" >&2; exit 1; }
    [ -e "$DEV" ] || { echo "boot partition not found" >&2; exit 1; }

    size=$(stat -c%s "$IMG")
    part=$(blockdev --getsize64 "$DEV")
    [ "$size" -le "$part" ] || { echo "image does not fit the partition" >&2; exit 1; }
    [ "$(head -c 8 "$IMG")" = "ANDROID!" ] || { echo "not an Android boot image" >&2; exit 1; }

    if cmp -s -n "$size" "$IMG" "$DEV"; then
      echo "boot partition already matches $IMG"
      exit 0
    fi

    dd if="$DEV" of="$BACKUP" bs=1M conv=fsync status=none
    echo "saved previous boot image to $BACKUP"
    dd if="$IMG" of="$DEV" bs=1M conv=fsync status=none
    sync

    cmp -s -n "$size" "$IMG" "$DEV" || { echo "verification failed" >&2; exit 1; }
    echo "ok: boot partition matches $IMG"
  '';
in

{
  # Keep stage-1 out of the system closure; the boot image carries it.
  system.build.initialRamdisk = lib.mkForce (pkgs.runCommand "nullInitialRamdisk" { } ''
    mkdir -p $out
    touch $out/initrd
  '');

  environment.systemPackages = [ flashBoot ];

  systemd.tmpfiles.rules = [
    "d /var/lib/boot-image 0755 root root -"
  ];

  systemd.paths.boot-image-sync = {
    wantedBy = [ "multi-user.target" ];
    pathConfig.PathChanged = "/var/lib/boot-image/boot.img";
  };

  systemd.services.boot-image-sync = {
    wantedBy = [ "multi-user.target" ];
    after = [ "local-fs.target" ];
    before = [ "cage-tty1.service" ];
    serviceConfig.Type = "oneshot";
    script = ''
      if [ -e /var/lib/boot-image/boot.img ]; then
        ${flashBoot}/bin/flash-boot /var/lib/boot-image/boot.img
      fi
    '';
  };
}
