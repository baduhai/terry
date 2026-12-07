{ config, lib, pkgs, ... }:

let
  # Only the touchscreen controller firmware is needed before the root
  # filesystem is mounted (it is requested as soon as the nt36xxx module is
  # loaded).  Everything else is only useful in stage-2.
  initrdFirmware = pkgs.runCommand "xiaomi-vayu-initrd-firmware" { } ''
    mkdir -p $out/lib/firmware
    cp -rv ${config.mobile.device.firmware}/lib/firmware/novatek $out/lib/firmware/
  '';

  # tqftpserv is pinned by Mobile NixOS to a 2020 snapshot, before it learned
  # to decompress firmware, while Mobile NixOS compresses everything in
  # hardware.firmware.  tqftpserv serves files relative to the directory of
  # the MPSS firmware-name (qcom/sm8150/Xiaomi/vayu), so expose that directory
  # uncompressed at the path its Mobile NixOS patch reads.
  vayuFirmware = pkgs.runCommand "xiaomi-vayu-uncompressed-firmware" { } ''
    mkdir -p $out/share/uncompressed-firmware/qcom/sm8150/Xiaomi
    ln -s ${config.mobile.device.firmware}/lib/firmware/qcom/sm8150/Xiaomi/vayu \
      $out/share/uncompressed-firmware/qcom/sm8150/Xiaomi/vayu
  '';
in
{
  options.mobile.hardware.socs.qualcomm-sm8150.enable = lib.mkOption {
    type = lib.types.bool;
    default = false;
    description = "Enable when SoC is SM8150";
  };

  options.mobile.device.vayu.panel = lib.mkOption {
    type = lib.types.enum [ "huaxing" "tianma" ];
    default = "huaxing";
    description = ''
      Display panel variant.  `huaxing` (CSOT) units report panel id
      `42_02_0b`; `tianma` units report `36_02_0a`.
    '';
  };

  config = {
    mobile.hardware.socs.qualcomm-sm8150.enable = lib.mkDefault true;
    mobile.system.system = "aarch64-linux";

    mobile.device.name = "xiaomi-vayu";
    mobile.device.identity = {
      name = "POCO X3 Pro";
      manufacturer = "Xiaomi";
    };
    mobile.device.supportLevel = "best-effort";

    mobile.hardware = {
      soc = "qualcomm-sm8150";
      ram = 6 * 1024;
      screen = {
        width = 1080;
        height = 2400;
      };
    };

    mobile.device.firmware = pkgs.callPackage ./firmware { };

    hardware.enableRedistributableFirmware = true;

    # Qualcomm Android boot image, flashed to the `boot` partition.  The root
    # filesystem is a plain ext4 image flashed to `userdata`; there is no A/B
    # scheme and no separate recovery partition we care about.
    mobile.system.type = "android";
    mobile.system.android = {
      ab_partitions = false;
      has_recovery_partition = false;
      system_partition_destination = "userdata";
      bootimg.flash = {
        offset_base = "0x00000000";
        offset_kernel = "0x00008000";
        offset_ramdisk = "0x01000000";
        offset_second = "0x00f00000";
        offset_tags = "0x00000100";
        pagesize = "4096";
      };
      # The POCO X3 Pro bootloader expects the DTB appended to the kernel.
      appendDTB = [
        "dtbs/qcom/sm8150-xiaomi-vayu-${config.mobile.device.vayu.panel}.dtb"
      ];
    };

    # The WCN3990's Wi-Fi firmware runs on the modem DSP on sm8150: MPSS boots
    # modem.mbn, fetches wlanmdsp.mbn through tqftpserv, and only then exposes
    # the WLFW QMI service that ath10k_snoc connects to.  Without tqftpserv
    # (and rmtfs for the modem's EFS partitions) the modem never gets that
    # far and ath10k waits forever, with no wlan0.  rmtfs is read-only, so the
    # stock modemst1/modemst2/fsg/fsc partitions are never written to.
    #
    # No userspace qrtr-ns is needed: this kernel's qrtr module starts the
    # in-kernel name service itself (net/qrtr/ns.c), so running the old
    # userspace daemon would just fail to bind the control port.
    environment.pathsToLink = [ "/share/uncompressed-firmware" ];
    environment.systemPackages = [ vayuFirmware ];

    systemd.services = {
      rmtfs = {
        description = "Qualcomm Remote Filesystem Service";
        wantedBy = [ "multi-user.target" ];
        serviceConfig = {
          ExecStart = "${pkgs.rmtfs}/bin/rmtfs -r -P";
          Restart = "always";
          RestartSec = "1s";
        };
      };

      tqftpserv = {
        description = "TFTP server for the modem's firmware requests";
        wantedBy = [ "multi-user.target" ];
        serviceConfig = {
          ExecStart = "${pkgs.tqftpserv}/bin/tqftpserv";
          Restart = "always";
          RestartSec = "1s";
        };
      };

      # MPSS is not auto-booted, and its boot is what fetches wlanmdsp.mbn and
      # exposes the WLFW QMI service ath10k_snoc needs.  Start it once
      # tqftpserv and rmtfs are serving firmware and EFS.
      modem-start = {
        description = "Start the modem DSP so WCN3990 Wi-Fi can attach";
        wantedBy = [ "multi-user.target" ];
        after = [ "tqftpserv.service" "rmtfs.service" ];
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
        };
        script = ''
          for r in /sys/class/remoteproc/*/; do
            read -r name < "$r/name" || continue
            if [ "$name" = modem ]; then
              read -r state < "$r/state" || true
              if [ "$state" = offline ]; then
                echo start > "$r/state"
              fi
              exit 0
            fi
          done
        '';
      };
    };

    mobile.boot.stage-1 = {
      compression = "xz";

      # Overridden by the flake with the kernel built for this system.  Keeping
      # this as the default makes the device usable from plain `nix-build` too.
      kernel.package = lib.mkDefault (pkgs.callPackage ./kernel { });

      # The NT36672 touchscreen driver is built into the kernel, so there is
      # nothing to modprobe; its firmware is still shipped in the initrd
      # because the driver probes before the root filesystem exists.
      firmware = [ initrdFirmware ];
    };
  };
}
