{ mobile-nixos
, fetchurl
, kmod
, pahole
, python3
, zlib
, zstd
, ...
}:

mobile-nixos.kernel-builder {
  version = "7.0.0";
  modDirVersion = "7.0.0";

  src = fetchurl {
    url = "https://gitlab.postmarketos.org/soc/qualcomm-sm8150/linux/-/archive/v7.0.0-sm8150/linux-v7.0.0-sm8150.tar.gz";
    hash = "sha256-cIqXhI8+DpNVPDAyj1o9Kp6itIOo4HLpc7M6MIcchas=";
  };

  configfile = ./config.aarch64;

  # Taken from pmaports' linux-postmarketos-qcom-sm8150 aport.
  patches = [
    # Cepheus (Mi 9) only; the vayu DTS already enables UFS.  Kept for parity
    # with the known-good image.
    ./0001-enable-ufs.patch
    ./0002-libbpf-Fix-UAF-in-strset__add_str.patch
    ./0003-xiaomi-vayu-fix-otg.patch
    # Keep the Type-C data role host-only.  With a powered Ethernet adapter,
    # plugging its PD input made the port swap power role to sink and briefly
    # swap data role to device; that deregistered the xHCI host and the
    # adapter never re-enumerated until it was replugged.
    ./0006-vayu-typec-data-host.patch
    # The port is sink-only: it never sources VBUS, so plugging the adapter's
    # PD input no longer triggers a source->sink transition (and the DWC3 host
    # teardown that came with it).  The adapter must be externally powered;
    # with host-only data the phone is a sink DFP and can still be the USB
    # host for the Ethernet adapter.
    ./0009-vayu-typec-power-sink.patch
    # TCPM sets USB_ROLE_NONE for a host-only (DFP) port that is sinking
    # power.  That tears down the DWC3 host controller on the PD event.
    # Keep the USB host role in that case; the port can sink power and still
    # be the data host.
    ./0007-tcpm-dfp-sink-keep-host.patch
    # ath10k_snoc wants five WCN3990 supplies.  vayu only lists four, so the
    # second 3.3 V antenna rail was left as a dummy regulator.  Use the same
    # PM8150L LDO10 rail as the other sm8150 boards.
    ./0010-vayu-wifi-ch1-supply.patch
    # The WCN3990 firmware advertises 80+80 MHz and 160 MHz SGI, but the
    # part is 80 MHz only.  Some APs reject the 5 GHz association with
    # status 18 (denied rates) when those capabilities are present.
    ./0011-ath10k-wcn3990-vht-caps.patch
  ];

  # `systemBuild-structuredConfig` (which applies the Mobile NixOS kernel
  # configuration on top of the postmarketOS config) comes from the pkgs set
  # built in flake.nix.

  isModular = true;
  isCompressed = "gz";
  enableLinuxLogoReplacement = false;

  nativeBuildInputs = [ kmod pahole python3 zlib zstd ];
}
