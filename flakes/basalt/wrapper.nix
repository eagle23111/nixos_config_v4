{
  lib,
  buildFHSEnv,
  python3,
  unwrapped,
  cudaPackages,
}: let
  pythonEnv = python3.withPackages (
    ps:
      with ps; [
        numpy
        jinja2
        markupsafe
        regex
        pyyaml
        tqdm
        pillow
        pypdf
        psutil
      ]
  );

  common = {
    name = "basalt-ada-env";
    targetPkgs = pkgs: [
      unwrapped
      pythonEnv
      cudaPackages.cuda_cudart
      cudaPackages.libcublas
      pkgs.ffmpeg-headless
    ];
    profile = ''
      export LD_LIBRARY_PATH="/run/opengl-driver/lib''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
    '';
  };

  mkEnv = bin:
    buildFHSEnv (common
      // {
        executableName = bin;
        runScript = bin;
      });
in {
  basalt = mkEnv "basalt";
  basalt-bench = mkEnv "basalt-bench";
  basalt-device = mkEnv "basalt-device";
  basalt-vision = mkEnv "basalt-vision";
}
