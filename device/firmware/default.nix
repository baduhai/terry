{ stdenvNoCC, fetchFromGitLab }:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "firmware-xiaomi-vayu";
  version = "9240ae83a70189c7513666a245a72de2c7aaf698";

  src = fetchFromGitLab {
    owner = "alinasrullayev";
    repo = "firmware-xiaomi-vayu";
    rev = finalAttrs.version;
    hash = "sha256-mE0oUDrNd0+nw6I9yo8l17raFKjqHzJ9CFQAgoPN7UQ=";
  };

  dontBuild = true;
  dontPatchELF = true;
  dontStrip = true;

  installPhase = ''
    mkdir -p $out/lib/firmware/qcom/sm8150/Xiaomi/vayu

    # The upstream tree stores this as `xiaomi/vayu`, but the DT (and thus the
    # kernel) request `Xiaomi/vayu`; postmarketOS renames it the same way.
    cp -r lib/firmware/qcom/sm8150/xiaomi/vayu/. $out/lib/firmware/qcom/sm8150/Xiaomi/vayu/

    cp -r lib/firmware/ath10k lib/firmware/novatek lib/firmware/qca $out/lib/firmware/
    cp lib/firmware/qcom/a630_gmu.bin lib/firmware/qcom/a630_sqe.fw \
       lib/firmware/qcom/a640_gmu.bin $out/lib/firmware/qcom/
  '';

  meta = {
    description = "Proprietary firmware blobs for the Xiaomi POCO X3 Pro (vayu)";
    license = [ ];
  };
})
