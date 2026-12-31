{inputs, ...}: {
  flake.nixosModules.zapretSetup = {
    config,
    pkgs,
    lib,
    ...
  }: let
    cfg = config.my.zapret;
    zdY = cfg.zapret-discord-youtube;
    src = pkgs.fetchFromGitHub {
      owner = "Flowseal";
      repo = "zapret-discord-youtube";
      rev = zdY.version;
      hash = zdY.hash;
    };

    f = list: pkgs.writeText "list.txt" ("\n" + (lib.strings.concatLines list));

    zapret2-discord-youtube = pkgs.stdenvNoCC.mkDerivation {
      pname = "zapret2-discord-youtube";
      version = zdY.version;
      inherit src;

      buildPhase = ''
        runHook preBuild
        mkdir -p lists-with-extra
        cat lists/list-general.txt ${f zdY.extraListGeneral} > lists-with-extra/list-general.txt
        : > lists-with-extra/list-general-user.txt
        if [ -f .service/ipset-service.txt ]; then
          cat .service/ipset-service.txt ${f zdY.extraIpsetAll} > lists-with-extra/ipset-all.txt
        else
          echo ".service/ipset-service.txt not found, using placeholder lists/ipset-all.txt"
          cat lists/ipset-all.txt ${f zdY.extraIpsetAll} > lists-with-extra/ipset-all.txt
        fi
        cat lists/list-exclude.txt ${f zdY.extraListExclude} > lists-with-extra/list-exclude.txt
        : > lists-with-extra/list-exclude-user.txt
        cat lists/ipset-exclude.txt ${f zdY.extraIpsetExclude} > lists-with-extra/ipset-exclude.txt
        : > lists-with-extra/ipset-exclude-user.txt
        cat lists/list-google.txt ${f zdY.extraListGoogle} > lists-with-extra/list-google.txt
        substituteInPlace lua/blobs.lua \
          --replace-fail 'local folders = { "", "bin/" }' "local folders = { \"$out/bin/\", \"\", \"bin/\" }"
        runHook postBuild
      '';

      installPhase = ''
        runHook preInstall
        mkdir -p $out/bin $out/lists $out/lua
        cp bin/*.bin $out/bin/
        cp lists-with-extra/*.txt $out/lists/
        cp lua/*.lua $out/lua/
        runHook postInstall
      '';
    };
    zd = zapret2-discord-youtube;

    batFileRaw = builtins.readFile "${src}/${zdY.batFileName}";
    batFileRawClean = lib.strings.replaceStrings ["\r"] [""] batFileRaw;
    batFileLines =
      lib.lists.filter
      (l: builtins.isString l && l != "" && !(lib.strings.hasPrefix "#" l) && !(lib.strings.hasPrefix "::" l))
      (builtins.split "\n" batFileRawClean);
    dropUntil = pred: list: let
      matches = lib.lists.filter (e: pred e.x) (lib.lists.imap0 (i: x: {inherit i x;}) list);
    in
      if matches == []
      then []
      else lib.lists.drop (builtins.head matches).i list;
    batFileFromStart = dropUntil (l: lib.strings.hasPrefix "start " l) batFileLines;
    quoteTokenize = str: let
      n = builtins.stringLength str;
      flush = state: let
        s = builtins.concatStringsSep "" state.cur;
      in
        if state.cur == []
        then state.tokens
        else state.tokens ++ [s];
      step = i: state:
        if i >= n
        then flush state
        else let
          c = builtins.substring i 1 str;
        in
          if c == "\""
          then
            step (i + 1) {
              inherit (state) tokens cur;
              inQuote = !state.inQuote;
            }
          else if c == " " && !state.inQuote
          then
            step (i + 1) {
              tokens = flush state;
              cur = [];
              inQuote = false;
            }
          else
            step (i + 1) {
              inherit (state) tokens;
              cur = state.cur ++ [c];
              inQuote = state.inQuote;
            };
    in
      step 0 {
        tokens = [];
        cur = [];
        inQuote = false;
      };
    joinedNoCaret = lib.strings.replaceStrings ["^"] [""] (lib.strings.concatStringsSep " " batFileFromStart);
    tokensClean = quoteTokenize joinedNoCaret;

    gameFilterEnabled = {
      tcp = zdY.gameFilter == "all" || zdY.gameFilter == "tcp";
      udp = zdY.gameFilter == "all" || zdY.gameFilter == "udp";
    };
    gameFilterTCP =
      if gameFilterEnabled.tcp
      then "1024-65535"
      else "12";
    gameFilterUDP =
      if gameFilterEnabled.udp
      then "1024-65535"
      else "12";

    wsMode = zdY.youtubeWS;
    wsActive = wsMode != "disabled";
    wsLight = wsMode == "ws-light";
    wsActions =
      {
        disabled = "";
        ws-fake = "--lua-desync=fake:blob=gz:tcp_seq=-10000:tcp_ack=-66000:ip_id=zero:repeats=5 --lua-desync=multidisorder:pos=1,midsld:ip_id=zero";
        ws-disorder = "--lua-desync=multidisorder:pos=1,midsld-1:ip_id=zero";
        ws-disorder2 = "--lua-desync=multidisorder:pos=1,sld+2,midsld+2,endhost-3:ip_id=zero";
        ws-light = "--lua-desync=multidisorder:pos=1,midsld-1:ip_id=zero";
      }.${
        wsMode
      };
    wsExtra =
      if wsMode == "ws-fake"
      then "--blob=gz:0x00000000"
      else "";
    wsOptions =
      if !wsActive
      then ""
      else
        lib.strings.concatStringsSep " " (
          [
            "--wf-tcp-empty=1"
            "--ipcache-hostname=1"
            "--lua-init=@${zd}/lua/wssize-compensate.lua"
            "--lua-init=@${zd}/lua/wssize-retry.lua"
          ]
          ++ lib.optional (wsExtra != "") wsExtra
        );
    wsProfile =
      if !wsActive
      then ""
      else if wsLight
      then "--name=GooglevideoWS --filter-tcp=443 --hostlist-domains=googlevideo.com --payload=tls_client_hello ${wsActions} --new"
      else "--name=GooglevideoWS --filter-tcp=443 --hostlist-domains=googlevideo.com --payload=all --in-range=-s1 --lua-desync=wssize_first_retry --lua-desync=wssize_compensate --in-range=x --lua-desync=wssize:wsize=1:scale=1 --payload=tls_client_hello ${wsActions} --new";

    substituted =
      lib.strings.replaceStrings
      [
        "%BIN%"
        "%LISTS%"
        "%LUA%"
        "%GameFilterTCP%"
        "%GameFilterUDP%"
        "%YoutubeWSOptions%"
        "%YoutubeWSProfile%"
      ]
      [
        "${zd}/bin/"
        "${zd}/lists/"
        "${zd}/lua/"
        gameFilterTCP
        gameFilterUDP
        wsOptions
        wsProfile
      ]
      joinedNoCaret;
    allTokens = quoteTokenize substituted;
    argTokens = dropUntil (s: lib.strings.hasPrefix "--" s) allTokens;
    extraOptions =
      lib.lists.filter
      (s: !(lib.strings.hasPrefix "--wf-" s) && !(lib.strings.hasPrefix "--lua-init=" s))
      argTokens;

    luaFiles =
      (lib.optionals (wsActive && !wsLight) [
        "${zd}/lua/wssize-compensate.lua"
        "${zd}/lua/wssize-retry.lua"
      ])
      ++ [
        "${zd}/lua/blobs.lua"
        "${zd}/lua/zapret-lib.lua"
        "${zd}/lua/zapret-antidpi.lua"
      ];

    findSingleTok = prefix: let
      matches = lib.lists.filter (s: lib.strings.hasPrefix prefix s) tokensClean;
    in
      if builtins.length matches == 1
      then builtins.head matches
      else throw "expected exactly one ${prefix} token, found ${toString (builtins.length matches)}";
    parsePortList = value: let
      parts = lib.strings.splitString "," value;
      realParts =
        lib.lists.filter
        (p: p != "" && !(lib.strings.hasPrefix "%" p))
        parts;
      toInt = s: builtins.fromJSON s;
      expand = p: let
        m = builtins.match "([0-9]+)-([0-9]+)" p;
        single = toInt p;
      in
        if m != null
        then let
          from = toInt (builtins.elemAt m 0);
          to = toInt (builtins.elemAt m 1);
        in
          builtins.genList (i: from + i) (to - from + 1)
        else [single];
    in
      lib.lists.flatten (map expand realParts);
    tcpPorts = parsePortList (lib.strings.removePrefix "--wf-tcp-out=" (findSingleTok "--wf-tcp-out="));
    udpPorts = parsePortList (lib.strings.removePrefix "--wf-udp-out=" (findSingleTok "--wf-udp-out="));
  in {
    options.my.zapret = {
      enable = lib.mkEnableOption "my zapret2 config";
      zapret-discord-youtube = {
        version = lib.mkOption {
          type = lib.types.singleLineStr;
          description = "Flowseal/zapret-discord-youtube release tag to use.";
        };
        hash = lib.mkOption {
          type = lib.types.singleLineStr;
          description = "sha256 hash of the Flowseal source (fetchFromGitHub).";
        };
        batFileName = lib.mkOption {
          type = lib.types.singleLineStr;
          description = "Which general (ALT*).bat strategy file to parse.";
        };
        youtubeWS = lib.mkOption {
          type = lib.types.enum ["disabled" "ws-fake" "ws-disorder" "ws-disorder2" "ws-light"];
          default = "disabled";
          description = ''
            YouTube WS mode, mirroring service.bat's load_youtube_ws (default
            ws-disorder, matching the repo default when utils/youtube_ws.enabled
            is absent). Controls the GooglevideoWS profile and the wssize Lua
            files handed to zapret2.
          '';
        };
        extraListGeneral = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [];
          description = "Extra entries appended to lists/list-general.txt.";
        };
        extraIpsetAll = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [];
          description = "Extra entries appended to the ipset-all list.";
        };
        extraListExclude = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [];
          description = "Extra entries appended to lists/list-exclude.txt.";
        };
        extraIpsetExclude = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [];
          description = "Extra entries appended to lists/ipset-exclude.txt.";
        };
        extraListGoogle = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [];
          description = "Extra entries appended to lists/list-google.txt.";
        };
        gameFilter = lib.mkOption {
          type = lib.types.enum ["disabled" "all" "tcp" "udp"];
          default = "disabled";
          description = ''
            Game filter mode, mirroring the "Game Filter" item in zapret
            service.bat: enables the TCP/UDP 1024-65535 game rule groups from the
            bat (%GameFilterTCP%/%GameFilterUDP%). When enabled, that range is
            queued via a dedicated nftables table (services.zapret2.firewall
            port lists cannot express ranges).
          '';
        };
      };
      package = lib.mkOption {
        type = lib.types.package;
        default = pkgs.zapret2;
        defaultText = "pkgs.zapret2";
        description = "The zapret2 package (nfqws2) to run.";
      };
    };

    config = lib.mkIf cfg.enable {
      services.zapret2 = {
        enable = true;
        package = cfg.package;
        files = luaFiles;
        extraOptions = extraOptions;
        firewall = {
          configureAutomatically = true;
          inherit tcpPorts udpPorts;
        };
      };

      networking.nftables.tables = lib.optionalAttrs (gameFilterEnabled.tcp || gameFilterEnabled.udp) {
        zapret2-gamefilter = {
          family = "inet";
          content = ''
            define ZDY_DESYNC_MARK = ${config.services.zapret2.firewall.desyncFwmark}
            define ZDY_QNUM = ${toString config.services.zapret2.firewall.queue}
            table inet zapret2-gamefilter {
              chain game-postrouting {
                type filter hook postrouting priority 101; policy accept;
                ${lib.optionalString gameFilterEnabled.tcp ''
              meta mark & $ZDY_DESYNC_MARK == 0 meta l4proto tcp tcp dport 1024-65535 ct original packets 1-16 queue num $ZDY_QNUM bypass
            ''}
                ${lib.optionalString gameFilterEnabled.udp ''
              meta mark & $ZDY_DESYNC_MARK == 0 meta l4proto udp udp dport 1024-65535 ct original packets 1-16 queue num $ZDY_QNUM bypass
            ''}
              }
            }
          '';
        };
      };
    };
  };

  flake.nixosModules.bypassCen = {pkgs, ...}: {
    imports = [
      inputs.self.nixosModules.zapretSetup
    ];
    my.zapret = {
      enable = true;
      zapret-discord-youtube = {
        version = "2.0.0";
        hash = "sha256-DBiGKOIH7zFetN12WB/MGiF6ipG8+EdliKkWzDBC83w=";
        batFileName = "general (ALT12).bat";
        youtubeWS = "ws-disorder2";

        extraListGeneral = ["flathub.org" "nix-community.cachix.org" "cache.nixos-cuda.org" "nixos-apple-silicon.cachix.org" "context7.com"];
      };
    };
    services.cloudflare-warp.enable = true;
  };
}
