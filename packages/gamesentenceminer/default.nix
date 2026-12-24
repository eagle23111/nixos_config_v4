{
  fetchurl,
  appimageTools,
  buildFHSEnv,
  writeShellScript,
  makeDesktopItem,
  zstd,
  ffmpeg,
  xclip,
}: let
  pname = "gamesentenceminer";
  version = "2026.9.4";

  src = fetchurl {
    url = "https://github.com/bpwhelan/GameSentenceMiner/releases/download/v${version}/GameSentenceMiner-${version}.AppImage";
    sha256 = "0fc700d249c9236bdde91ae3c8ca79ae9912a3d58b8d64d1b998689ee0701dae";
  };

  icon = fetchurl {
    url = "https://raw.githubusercontent.com/bpwhelan/GameSentenceMiner/v${version}/assets/gsm.png";
    hash = "sha256-9GRL8uXUAgkUSlvbm9Pv9o2poFVRGdW6s2ub/DeUD9M=";
  };

  desktopItem = makeDesktopItem {
    name = pname;
    desktopName = "GameSentenceMiner";
    genericName = "In-game sentence miner";
    comment = "In-game OCR and automated Anki card creation for language learning";
    exec = pname;
    icon = pname;
    terminal = false;
    categories = ["Game"];
    keywords = ["Anki" "OCR" "Language" "Learning"];
  };

  baseFhsEnvArgs = appimageTools.defaultFhsEnvArgs;

  appimageEnvArgs =
    baseFhsEnvArgs
    // {
      targetPkgs = pkgs:
        baseFhsEnvArgs.targetPkgs pkgs
        ++ [
          zstd
          ffmpeg
          xclip
        ];
    };

  prelaunch = writeShellScript "gsm-prelaunch" ''
    GSM_VENV_PY="$HOME/.config/GameSentenceMiner/python_venv/bin/python"
    exec appimage-exec.sh ${src} "$@"
  '';
in
  buildFHSEnv (
    appimageEnvArgs
    // {
      inherit pname version;
      name = pname;

      targetPkgs = pkgs:
        [appimageTools.appimage-exec]
        ++ appimageEnvArgs.targetPkgs pkgs;

      runScript = "${prelaunch}";

      # Bundle the desktop entry and icon in this package: adding it to
      # home.packages or environment.systemPackages is then all that's needed
      # for the app to appear in the launcher. Icon=${pname} resolves via the
      # hicolor theme once this package is on XDG_DATA_DIRS.
      extraInstallCommands = ''
        install -Dm644 ${desktopItem}/share/applications/${pname}.desktop $out/share/applications/${pname}.desktop
        install -Dm644 ${icon} $out/share/icons/hicolor/512x512/apps/${pname}.png
      '';

      meta = {
        description = "GameSentenceMiner (GSM): in-game OCR + automated Anki card creation for language learning (AppImage build)";
        homepage = "https://github.com/bpwhelan/GameSentenceMiner";
        license = "gpl3";
        platforms = ["x86_64-linux" "aarch64-linux"];
        mainProgram = pname;
        sourceProvenance = ["binaryNativeCode"];
        broken = false;
      };
    }
  )
