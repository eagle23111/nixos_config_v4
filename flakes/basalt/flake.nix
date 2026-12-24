{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

    basalt-ada-src = {
      #url = "github:KurrynDev13/Basalt-Ada/929c91f58df6341e3c4a720e09b0409d2b7c4286";
      url = "github:KurrynDev13/Basalt-Ada";
      flake = false;
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      basalt-ada-src,
      ...
    }:
    let
      models = [ "qwen4exp" ];
      cudaArch = "89";

      systems = [ "x86_64-linux" ];
      inherit (nixpkgs) lib;

      mkPkgs = system:
        let
          pkgs = import nixpkgs {
            inherit system;
            config = {
              cudaSupport = true;
              cudaCapabilities = [ "8.9" ];
              cudaForwardCompat = false;
              allowUnfreePredicate = pkg: pkgs._cuda.lib.allowUnfreeCudaPredicate pkg;
            };
          };
        in
        pkgs;

      pkgsFor = lib.genAttrs systems mkPkgs;
      cudaSetFor = pkgs: pkgs.cudaPackages_13_5;

      mkBasaltUnwrapped =
        {
          pkgs,
          modelsArg ? models,
          cudaArchArg ? cudaArch,
        }:
        pkgs.callPackage ./package.nix {
          src = basalt-ada-src;
          models = modelsArg;
          cudaArch = cudaArchArg;
          cudaPackages = cudaSetFor pkgs;
        };

      mkBasalt =
        {
          pkgs,
          modelsArg ? models,
          cudaArchArg ? cudaArch,
        }:
        let
          unwrapped = mkBasaltUnwrapped {
            inherit pkgs;
            modelsArg = modelsArg;
            cudaArchArg = cudaArchArg;
          };
        in
        pkgs.callPackage ./wrapper.nix {
          inherit unwrapped;
          cudaPackages = cudaSetFor pkgs;
        };

      mkBasaltConvert = { pkgs }:
        let
          pythonEnv = pkgs.python3.withPackages (ps: [ ps.numpy ps.regex ]);
        in
        pkgs.stdenv.mkDerivation {
          pname = "basalt-convert";
          version = "5d9d9c33";
          src = basalt-ada-src;
          phases = [ "installPhase" ];
          nativeBuildInputs = [ pkgs.makeWrapper ];
          installPhase = ''
            runHook preInstall
            install -d $out/libexec
            cp -a $src/tools $out/libexec/basalt-tools
            makeWrapper ${pythonEnv}/bin/python3 $out/bin/basalt-convert \
              --add-flags $out/libexec/basalt-tools/convert/convert.py
            runHook postInstall
          '';
        };

      perSystem = system: let
          pkgs = pkgsFor.${system};
          basalt = mkBasalt { inherit pkgs; };
          unwrapped = mkBasaltUnwrapped { inherit pkgs; };
        in
        {
          packages = {
            default = basalt.basalt;
            inherit (basalt)
              basalt
              basalt-bench
              basalt-device
              basalt-vision
              ;
            basalt-unwrapped = unwrapped;
            basalt-convert = mkBasaltConvert { inherit pkgs; };
          };

          devShells.default =
            let
              cuda = cudaSetFor pkgs;
            in
            pkgs.mkShell {
              packages =
                [
                  pkgs.cmake
                  pkgs.ninja
                  pkgs.python3
                ]
                ++ [
                  cuda.cuda_nvcc
                  cuda.cuda_cudart
                  (if builtins.hasAttr "cccl" cuda then cuda.cccl else cuda.cuda_cccl)
                  cuda.libcublas
                ];
            };
        };

      perSystemAll = lib.genAttrs systems perSystem;
    in
    {
      packages = lib.mapAttrs (_system: p: p.packages) perSystemAll;
      devShells = lib.mapAttrs (_system: p: p.devShells) perSystemAll;
      overlays.default = final: prev: {
        basalt-ada = mkBasalt { pkgs = prev; };
        basalt-ada-unwrapped = mkBasaltUnwrapped { pkgs = prev; };
        basalt-ada-convert = mkBasaltConvert { pkgs = prev; };
        mkBasalt =
          { modelsArg ? models, cudaArchArg ? cudaArch }:
          mkBasalt {
            pkgs = prev;
            inherit modelsArg cudaArchArg;
          };
      };
    };
}