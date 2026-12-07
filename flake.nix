{
  description = "Mobile NixOS for the Xiaomi POCO X3 Pro (vayu)";

  inputs = {
    mobile-nixos = {
      url = "github:NixOS/mobile-nixos";
      flake = false;
    };
    nixpkgs.url = "github:NixOS/nixpkgs/0bb7ec54c8483066ec9d7720e780a5caa71f8612";
    agenix.url = "github:ryantm/agenix";
    hermes-agent.url = "github:NousResearch/hermes-agent";
    llm-agents.url = "github:numtide/llm-agents.nix";
  };

  outputs = { self, mobile-nixos, nixpkgs, agenix, hermes-agent, llm-agents }:
    let
      system = "aarch64-linux";

      pkgs = import (mobile-nixos + "/pkgs.nix") { inherit system; };

      device = ./device;

      baseModules = [
        ./configuration.nix
        agenix.nixosModules.default
        hermes-agent.nixosModules.default
        {
          nixpkgs.overlays = [
            (final: prev: {
              agenix = agenix.packages.${pkgs.system}.default;
            })
          ];
          services.hermes-agent.package = llm-agents.packages.${pkgs.system}.hermes-agent;
          _module.args.inputs = { inherit nixpkgs; };
        }
      ];

      evalWith = configuration:
        import (mobile-nixos + "/lib/eval-with-configuration.nix") {
          inherit device pkgs configuration;
        };

      prelim = evalWith baseModules;
      structuredConfig = prelim.config.mobile.kernel.structuredConfig;

      kernelPkgs = (pkgs.extend (import (mobile-nixos + "/overlay/overlay.nix")))
        .extend (final: prev: {
          systemBuild-structuredConfig = version:
            let
              helpers = final.lib.kernel // (final.lib.kernel.whenHelpers version);
            in
            final.lib.mkMerge (map (fn: fn helpers) structuredConfig);
        });

      kernel = kernelPkgs.callPackage ./device/kernel { };

      cfg = evalWith (baseModules ++ [
        { mobile.boot.stage-1.kernel.package = kernel; }
      ]);
    in
    {
      nixosConfigurations.xiaomi-vayu = cfg.eval;

      packages.${system} = {
        inherit kernel;
        boot = cfg.config.mobile.outputs.android.android-bootimg;
        rootfs = cfg.config.mobile.generatedFilesystems.rootfs.imagePath;
        default = cfg.config.mobile.outputs.android.android-fastboot-images;
      };

      formatter.${system} = pkgs.nixfmt-rfc-style;
    };
}
