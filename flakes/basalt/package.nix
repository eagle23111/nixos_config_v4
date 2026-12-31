{
  lib,
  stdenv,
  cmake,
  ninja,
  python3,
  uv,
  fetchurl,
  src,
  cudaPackages,
  models ? ["qwen4exp"],
  cudaArch ? "89",
}:
assert lib.elem cudaArch [
  "89"
  "120"
  "121"
];
assert models != [];
# --- The server's Python environment, made hermetically -------------------------
#
# Upstream (cmake/python_env.cmake, added 2026-12-12) would rather download a
# pinned uv release at configure time and `uv sync` it from PyPI into .venv in
# the source tree.  Neither works in the Nix sandbox (no network), so the build
# passes -DBASALT_PYTHON_ENV=OFF — upstream's own escape hatch, "leaves the
# environment to the caller" — and this derivation becomes that caller:
#
#   * $out/.venv is created with `uv venv` over the build python3 and filled
#     with the exact wheels uv.lock pins, fetched into the store by hash (the
#     hashes are the lock's own, so `uv pip install --no-index` is offline and
#     reproducible);
#   * uv.lock itself ships in $out, because `basalt serve` runs
#     serve/doctor.py first and doctor checks the interpreter against it
#     (missing package or wrong version ⇒ serve refuses to start);
#   * `basalt serve` prefers <install root>/.venv/bin/python over PATH
#     (src/platform/system.cpp), so the venv is what the server runs on.
#
# Wheel choice follows the lock, not nixpkgs: nixpkgs versions differ from the
# pins (e.g. numpy 2.5.4 vs 2.5.3), so python3.withPackages would not pass
# doctor.  Selection is for CPython <python3's version> on x86_64-linux/glibc:
# exact cp<ver> wheels, else stable-abi (cp<NN>-abi3, NN ≤ target), else
# py3-none-any; musllinux and foreign-platform wheels are skipped.
  let
    lock = builtins.fromTOML (builtins.readFile "${src}/uv.lock");

    pyVersion = python3.pythonVersion; # "3.14"
    cpTag = "cp" + lib.replaceStrings ["."] [""] pyVersion; # "cp314"

    # The project's own entry lists its runtime dependencies (the server's).
    project = builtins.head (
      builtins.filter (p: ((p.source or {}).virtual or "") == ".") lock.package
    );
    depNames = map (d: lib.toLower d.name) project.dependencies;

    lockByName = lib.listToAttrs (
      map (p: {
        name = lib.toLower p.name;
        value = p;
      })
      lock.package
    );

    # "{dist}-{version}-{python}-{abi}-{platform}.whl"
    wheelTags = w: let
      fileName = lib.last (lib.splitString "/" w.url);
      parts = lib.splitString "-" (lib.removeSuffix ".whl" fileName);
    in {
      inherit fileName;
      python = lib.elemAt parts 2;
      abi = lib.elemAt parts 3;
      platform = lib.elemAt parts 4;
    };

    usableWheel = w: let
      t = wheelTags w;
      # glibc x86_64 linux (manylinux or plain linux), never musl
      linuxX86_64 =
        lib.hasInfix "x86_64" t.platform
        && lib.hasInfix "linux" t.platform
        && !(lib.hasInfix "musllinux" t.platform);
    in
      (t.python == "py3" && t.abi == "none" && t.platform == "any")
      || (t.python == cpTag && t.abi == cpTag && linuxX86_64)
      || (
        # stable-abi wheels built for an older CPython still run here
        lib.hasPrefix "cp" t.python
        && t.abi == "abi3"
        && linuxX86_64
        && lib.toInt (lib.removePrefix "cp" t.python) <= lib.toInt (lib.removePrefix "cp" cpTag)
      );

    selectWheel = name: let
      pkg = lockByName.${name};
      wheels = lib.filter usableWheel (pkg.wheels or []);
      exact = lib.filter (w: (wheelTags w).python == cpTag) wheels;
      abi3 = lib.filter (w: (wheelTags w).abi == "abi3") wheels;
      pure = lib.filter (w: (wheelTags w).platform == "any") wheels;
      candidates = lib.filter (l: l != []) [
        exact
        abi3
        pure
      ];
    in
      if candidates == []
      then throw "basalt: uv.lock pins no ${name} wheel for ${cpTag} on x86_64-linux; the venv cannot be built offline"
      else lib.head (lib.head candidates);

    selected =
      map (name: {
        inherit name;
        wheel = selectWheel name;
      })
      depNames;

    # "name==version" requirements, versions straight from the lock
    requirements = map (s: "${s.name}==${lockByName.${s.name}.version}") selected;

    # One store path per wheel, content verified against the lock's own hash.
    wheelDir = stdenv.mkDerivation {
      name = "basalt-ada-server-wheels-${pyVersion}";
      dontUnpack = true;
      buildCommand =
        "mkdir -p $out\n"
        + lib.concatMapStringsSep "\n" (
          s: let
            fetched = fetchurl {
              url = s.wheel.url;
              hash = s.wheel.hash;
            };
          in "cp ${fetched} \"$out/${(wheelTags s.wheel).fileName}\""
        )
        selected;
    };
  in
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
        uv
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
        # No uv download / `uv sync` at configure time (no network in the sandbox);
        # the venv below is the environment upstream's flag defers to.
        "-DBASALT_PYTHON_ENV=OFF"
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

        # Upstream 0.8.0 removed basalt-probe (changelog: "no shims") and ships
        # basalt-device beside basalt-bench (its h2d measurement helper).
        for b in basalt basalt-bench basalt-vision basalt-device; do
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

        # The server's Python environment and the lock serve/doctor.py checks it
        # against (see the header of this file).  Offline by construction:
        # --no-index --find-links only sees the wheels fetched above.
        install -Dm644 "$src_bin/../uv.lock" "$out/uv.lock"
        export UV_PYTHON_DOWNLOADS=never
        # The build sandbox has no writable HOME; keep uv's cache out of its way.
        export UV_CACHE_DIR="$(mktemp -d)/uv-cache"
        uv venv --python ${python3}/bin/python3 "$out/.venv"
        uv pip install \
          --python "$out/.venv/bin/python" \
          --no-index \
          --find-links ${wheelDir} \
          ${lib.escapeShellArgs requirements}

        runHook postInstall
      '';

      meta = with lib; {
        description = "Basalt-Ada: local 3-tier (VRAM/RAM/SSD) MoE inference engine, Ada Lovelace (sm_89) fork of Basalt";
        homepage = "https://github.com/KurrynDev13/Basalt-Ada";
        license = licenses.mit;
        platforms = ["x86_64-linux"];
        mainProgram = "basalt";
      };
    })
