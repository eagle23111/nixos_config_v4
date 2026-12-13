{
  description = "Strata: the CUDA engine (strata-engine) and the terminal (strata)";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    strataSrc = { url = "github:Niko1221/Strata/7db50583baa0cb355bcb156cd51651260c771546"; flake = false; };
  };

  outputs = { self, nixpkgs, strataSrc }:
    let
      system = "x86_64-linux";

      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
        config.cudaSupport = true;
      };

      cudaPackages = pkgs.cudaPackages_13_0;
      cuda = cudaPackages.cudatoolkit;
      cudaCc = cudaPackages.backendStdenv.cc;

      terminalSrc = pkgs.runCommand "strata-terminal-src" { } ''
        cp -a ${strataSrc}/terminal $out
      '';
      engineSrc = pkgs.runCommand "strata-engine-src" { } ''
        cp -a ${strataSrc}/engine $out
      '';
      visionSrcPath = pkgs.runCommand "strata-vision-src" { } ''
        cp -a ${strataSrc}/terminal/tools/vision $out
      '';

      pythonEnv = pkgs.python3.withPackages (ps: [
        ps.numpy ps.jinja2 ps.regex ps.pyyaml ps.tqdm ps.requests ps.pillow ps.psutil
        ps.zstandard ps.rich ps.textual
      ]);

      strata-terminal-inner = pkgs.stdenv.mkDerivation {
        pname = "strata-terminal";
        version = "0.2.29";
        src = terminalSrc;
        nativeBuildInputs = [ pkgs.makeWrapper pythonEnv ];
        buildPhase = "true";
        installPhase = ''
          mkdir -p $out/bin
          cp -a . $out/strata
          makeWrapper ${pythonEnv}/bin/python3 $out/bin/strata \
            --add-flags "$out/strata/strata.py"
        '';
        meta.description = "The Strata terminal: the strata command (serve, launch, monitor)";
      };

      strata-terminal = pkgs.buildFHSEnv {
        pname = "strata";
        version = "0.2.29";
        executableName = "strata";
        targetSystems = [ system ];
        baseName = "strata-fhs";
        runScript = "${strata-terminal-inner}/bin/strata";
        requiredSystemPackages = [
          pkgs.glibc
          pkgs.glibcLocales
          pkgs.stdenv.cc.cc.lib
        ];
        meta = {
          mainProgram = "strata";
          description = "The Strata terminal running inside an FHS namespace (so the runtime-downloaded engine sees /lib64 and the driver)";
        };
      };


      strata-engine = pkgs.stdenv.mkDerivation {
        pname = "strata-engine";
        version = "0.1.77";
        src = engineSrc;
        visionSrc = visionSrcPath;
        nativeBuildInputs = [ pkgs.cmake pkgs.ninja cuda pkgs.autoAddDriverRunpath ];
        configurePhase = ''
          runHook preConfigure
          mkdir -p work/terminal/tools
          ln -s $src work/engine
          cp -a $visionSrc work/terminal/tools/vision
          export CUDAToolkit_ROOT=${cuda}
          export CXX=${cudaCc}/bin/g++
          export CUDAHOSTCXX=$CXX
          cmake -G Ninja -S work/engine -B build \
            -DCMAKE_BUILD_TYPE=Release \
            -DSTRATA_ENABLE_CUDA=ON \
            -DSTRATA_BUILD_TESTS=OFF \
            -DSTRATA_EXPERIMENTAL_SM60=OFF \
            -DSTRATA_NATIVE_EXPERTS=ON \
            -DSTRATA_PORTABLE=ON \
            -DSTRATA_Q6K_EXPERTS=ON \
            -DCMAKE_CUDA_ARCHITECTURES="75-real;86-real;89-real;120-real;120-virtual"
          cmake -G Ninja -S work/terminal/tools/vision -B build-vision \
            -DCMAKE_BUILD_TYPE=Release \
            -DSTRATA_VISION_CUDA=ON \
            -DSTRATA_PORTABLE=ON \
            -DCMAKE_CUDA_ARCHITECTURES="75-real;86-real;89-real;120-real;120-virtual"
        '';
        buildPhase = ''
          runHook preBuild
          cmake --build build --target strata strata-inkling -j $NIX_BUILD_CORES
          cmake --build build-vision --target strata-vision -j $NIX_BUILD_CORES
        '';
        installPhase = ''
          mkdir -p $out/bin
          cp build/strata $out/bin/
          cp build-vision/bin/strata-vision $out/bin/
          ink=$(find build -type f -name strata-inkling | head -1)
          if [ -z "$ink" ]; then echo "strata-inkling binary not found under build/" >&2; exit 1; fi
          cp "$ink" $out/bin/
        '';
        meta.description = "The Strata engine for NVIDIA GPUs (CUDA 13.0, sm_75..sm_120), the strata-vision picture reader, and strata-inkling (Inkling-2-Mini shape engine)";
      };

      ldAppend = "$" + "{LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}";

      devShell = pkgs.mkShell {
        packages = with pkgs; [
          python3
          cuda
          cmake
          ninja
        ];
        shellHook = ''
          export CUDA_HOME=${cuda}
          export CUDA_PATH=${cuda}
          export CUDAHOSTCXX=${cudaPackages.backendStdenv.cc}/bin/c++
          # The pip wheels in .venv (numpy, pillow, ...) need libstdc++ and zlib; the engine needs the driver's libcuda.
          export LD_LIBRARY_PATH=/run/opengl-driver/lib:${pkgs.lib.makeLibraryPath [ cudaPackages.backendStdenv.cc.cc.lib pkgs.zlib ]}${ldAppend}
        '';
      };
    in
    {
      packages.${system} = {
        default = strata-terminal;
        inherit strata-engine strata-terminal;
      };
      devShells.${system}.default = devShell;
      devShell = { x86_64-linux = devShell; };
    };
}
