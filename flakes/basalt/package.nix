{
  lib,
  stdenv,
  cmake,
  ninja,
  python3,
  src,
  cudaPackages,
  models ? [ "qwen4exp" ],
  cudaArch ? "89",
}:

assert lib.elem cudaArch [
  "89"
  "120"
  "121"
]; 

assert models != [ ]; 

stdenv.mkDerivation (finalAttrs: {
  pname = "basalt-ada";
  version = "6200958-unstable-2026-12-06";

  inherit src;

  strictDeps = true;
  __structuredAttrs = true;

  nativeBuildInputs = [
    cmake
    ninja
    python3
    cudaPackages.cuda_nvcc
    cudaPackages.cuda_cudart
    (cudaPackages.cccl or cudaPackages.cuda_cccl) 
    cudaPackages.libcublas 
  ];

  buildInputs = [
    cudaPackages.cuda_cudart 
    cudaPackages.libcublas
  ];

  cmakeFlags = [
    "-DCMAKE_BUILD_TYPE=Release"
    "-DCMAKE_CUDA_ARCHITECTURES=${cudaArch}"
    "-DBASALT_MODELS=${lib.concatStringsSep ";" models}"
    "-DBUILD_TESTING=OFF"
    "-DWERROR=OFF"
  ];

  installPhase = ''
    runHook preInstall

    mkdir -p "$out/bin"

    src_bin=""
    for d in "$PWD" "$PWD/.." "$PWD/../.." /build/source /build; do
      if [ -x "$d/bin/basalt" ] && [ -x "$d/bin/basalt-bench" ]; then
        src_bin="$d/bin"
        break
      fi
    done
    if [ -z "$src_bin" ]; then
      echo "installPhase: basalt binaries not found (looked in $PWD, $PWD/.., /build/source/bin, /build/bin)" >&2
      exit 1
    fi
    echo "installPhase: using binaries from $src_bin"

    for b in basalt basalt-bench basalt-probe basalt-vision; do
      if [ ! -x "$src_bin/$b" ]; then
        echo "installPhase: binary '$b' not found in $src_bin" >&2
        exit 1
      fi
      install -Dm755 "$src_bin/$b" "$out/bin/$b"
    done

    cp -R "$src_bin/../serve" "$out/serve"
    cp -R "$src_bin/../data" "$out/data"

    install -Dm644 "$src_bin/../tools/tokenizer.py" "$out/tools/tokenizer.py"
    install -Dm644 "$src_bin/../tools/model_file.py" "$out/tools/model_file.py"
    install -Dm644 "$src_bin/../tools/migrations/config_v1_to_v2.py" \
      "$out/tools/migrations/config_v1_to_v2.py"

    runHook postInstall
  '';

  meta = with lib; {
    description = "Basalt-Ada: local 3-tier (VRAM/RAM/SSD) MoE inference engine, Ada Lovelace (sm_89) fork of Basalt";
    homepage = "https://github.com/KurrynDev13/Basalt-Ada";
    license = licenses.mit;
    platforms = [ "x86_64-linux" ];
    mainProgram = "basalt";
  };
})