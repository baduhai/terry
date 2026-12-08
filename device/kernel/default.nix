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
    ./0002-libbpf-Fix-UAF-in-strset__add_str.patch
    ./0003-xiaomi-vayu-fix-otg.patch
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
