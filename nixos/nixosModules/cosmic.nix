{inputs, ...}: {
  flake.nixosModules.cosmic = {pkgs, ...}: {
    imports = [
      # inputs.nixos-cosmic.nixosModules.default
    ];
    services.displayManager.cosmic-greeter.enable = true;
    services.desktopManager.cosmic.enable = true;
    environment.systemPackages = with pkgs; [
      wl-clipboard
    ];
    systemd.services.monitord.wantedBy = ["multi-user.target"];

    systemd.user.services.xdg-desktop-portal-cosmic = {
      wantedBy = pkgs.lib.mkForce ["graphical-session.target"];
      unitConfig.ConditionEnvironment = "WAYLAND_DISPLAY";
    };

    /*
      xdg.portal = {
      enable = true;

      extraPortals = with pkgs; [
        xdg-desktop-portal-cosmic
        xdg-desktop-portal-gtk
      ];

      configPackages = with pkgs; [
        xdg-desktop-portal-cosmic
        xdg-desktop-portal-gtk
      ];

      config.common.default = "cosmic";
    };
    */
    home-manager.sharedModules = [inputs.self.homeModules.cosmic];

    services.flatpak.enable = true;
    security.rtkit.enable = true;

    hardware.i2c.enable = true;
    boot.kernelModules = ["i2c-dev"];
    services.udev.packages = [pkgs.ddcutil];
    environment.sessionVariables.COSMIC_DATA_CONTROL_ENABLED = 1;
  };

  flake.homeModules.cosmic = {
    pkgs,
    lib,
    config,
    ...
  }: {
    imports = [
      #inputs.self.homeModules.zen-browser
      inputs.self.homeModules.zsh
      inputs.self.homeModules.librewolf

      inputs.self.homeModules."cosmic@config"
    ];

    xdg.enable = true;

    stylix.enable = true;
    stylix.polarity = "dark";
    stylix.autoEnable = true;
    stylix.base16Scheme = "${pkgs.base16-schemes}/share/themes/espresso.yaml";

    stylix.targets.librewolf.enable = true;

    stylix.targets.qt = {
      enable = true;
      platform = "qtct"; # or "gtk" if you prefer, but "qtct" is the most reliable for custom themes.
    };

    stylix.cursor = {
      package = pkgs.numix-cursor-theme;
      name = "Numix-Cursor";
      size = 24;
    };
    stylix.icons = {
      enable = true;
      package = pkgs.numix-icon-theme-circle;
      dark = "Numix-Circle";
      light = "Numix-Circle-Light";
    };

    stylix.fonts = {
      serif = {
        package = pkgs.nerd-fonts.terminess-ttf;
        name = "Terminess Nerd Font Medium";
      };
      sansSerif = {
        package = pkgs.nerd-fonts.terminess-ttf;
        name = "Terminess Nerd Font Medium";
      };
      monospace = {
        package = pkgs.nerd-fonts.terminess-ttf;
        name = "Terminess Nerd Font Mono Medium";
      };
      emoji = {
        package = pkgs.twemoji-color-font;
        name = "Twitter Color Emoji";
      };
    };

    #security.pam.services.gdm.enableGnomeKeyring = true;
    #security.pam.services.login.enableGnomeKeyring = true;

    # 4. Explicitly create and enable the systemd user service for the COSMIC backend
    systemd.user.services.xdg-desktop-portal-cosmic = {
      Unit.Description = "COSMIC XDG Desktop Portal";
      Service.ExecStart = "${pkgs.xdg-desktop-portal-cosmic}/libexec/xdg-desktop-portal-cosmic";
      Service.Restart = "on-failure";
      Install.WantedBy = ["default.target"];
    };

    i18n.inputMethod = {
      enable = false;
      type = "fcitx5";
      fcitx5 = {
        waylandFrontend = true;
        addons = with pkgs; [
          fcitx5-mozc
          fcitx5-gtk
          fcitx5-table-extra
        ];
        settings.inputMethod = {
          GroupOrder."0" = "Default";
          GroupOrder."1" = "Mozc";
          "Groups/0".Name = "Default";
          "Groups/0"."Default Layout" = "us,ru";
          "Groups/0".DefaultIM = "keyboard-us";
          "Groups/0/Items/0".Name = "keyboard-us";
          "Groups/0/Items/1".Name = "keyboard-ru";
          "Groups/1".Name = "Mozc";
          "Groups/1"."Default Layout" = "us";
          "Groups/1".DefaultIM = "mozc";
          "Groups/1/Items/0".Name = "mozc";
          "Groups/1/Items/0".Layout = "us";
        };
      };
    };

    xdg.mimeApps = {
      enable = true;
      defaultApplications = {
        # "inode/directory" = ["org.kde.dolphin.desktop"];
        # "text/plain" = ["org.gnome.Evince.desktop"];
        "application/pdf" = ["org.gnome.Evince.desktop"];
        "x-scheme-handler/mailto" = ["org.gnome.Evolution.desktop"];
        #"text/calendar" = ["gnome-calendar.desktop"];
        /*
          "image/*" = ["org.kde.gwenview.desktop"];
        "image/avif" = ["org.kde.gwenview.desktop"];
        "image/bmp" = ["org.kde.gwenview.desktop"];
        "image/gif" = ["org.kde.gwenview.desktop"];
        "image/heif" = ["org.kde.gwenview.desktop"];
        "image/heic" = ["org.kde.gwenview.desktop"];
        "image/jpeg" = ["org.kde.gwenview.desktop"];
        "image/jpg" = ["org.kde.gwenview.desktop"];
        "image/png" = ["org.kde.gwenview.desktop"];
        "image/svg" = ["org.kde.gwenview.desktop"];
        "image/svg+xml" = ["org.kde.gwenview.desktop"];
        "image/tiff" = ["org.kde.gwenview.desktop"];
        "image/webp" = ["org.kde.gwenview.desktop"];
        "image/x-bmp" = ["org.kde.gwenview.desktop"];
        "image/x-gif" = ["org.kde.gwenview.desktop"];
        "image/x-icon" = ["org.kde.gwenview.desktop"];
        "image/x-jpeg" = ["org.kde.gwenview.desktop"];
        "image/x-png" = ["org.kde.gwenview.desktop"];
        "image/x-tiff" = ["org.kde.gwenview.desktop"];
        "image/x-webp" = ["org.kde.gwenview.desktop"];
        "image/x-wmf" = ["org.kde.gwenview.desktop"];
        "image/vnd.microsoft.icon" = ["org.kde.gwenview.desktop"];
        "image/vnd.adobe.photoshop" = ["org.kde.gwenview.desktop"];
        "image/vnd.wap.wbmp" = ["org.kde.gwenview.desktop"];
        */

        "video/mp4" = ["mpv.desktop"];
        "video/mpeg" = ["mpv.desktop"];
        "video/ogg" = ["mpv.desktop"];
        "video/webm" = ["mpv.desktop"];
        "video/quicktime" = ["mpv.desktop"];
        "video/x-msvideo" = ["mpv.desktop"];
        "video/x-matroska" = ["mpv.desktop"];
        "video/x-ms-wmv" = ["mpv.desktop"];
        "video/x-flv" = ["mpv.desktop"];
        "video/flv" = ["mpv.desktop"];
        "video/3gpp" = ["mpv.desktop"];
        "video/3gpp2" = ["mpv.desktop"];
        "video/mp2t" = ["mpv.desktop"];
        "video/x-m4v" = ["mpv.desktop"];
        "video/vnd.avi" = ["mpv.desktop"];
        "video/vnd.dlna.mpeg-tts" = ["mpv.desktop"];
        "video/x-ogm" = ["mpv.desktop"];
        "video/x-ogm+ogg" = ["mpv.desktop"];

        "application/json" = ["librewolf.desktop"];
        "application/x-extension-htm" = ["librewolf.desktop"];
        "application/x-extension-html" = ["librewolf.desktop"];
        "application/x-extension-shtml" = ["librewolf.desktop"];
        "application/x-extension-xht" = ["librewolf.desktop"];
        "application/x-extension-xhtml" = ["librewolf.desktop"];
        "application/xhtml+xml" = ["librewolf.desktop"];
        "text/html" = ["librewolf.desktop"];
        "x-scheme-handler/about" = ["librewolf.desktop"];
        "x-scheme-handler/chrome" = ["librewolf.desktop"];
        "x-scheme-handler/http" = ["librewolf.desktop"];
        "x-scheme-handler/https" = ["librewolf.desktop"];
      };
    };

    home.packages = with pkgs; [
      gnome-text-editor
      evolution

      inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.mpvWithAnki

      # fonts
      nerd-fonts.terminess-ttf
      #twemoji-color-font
      nerd-fonts.fira-code
      dejavu_fonts
      liberation_ttf
      noto-fonts-cjk-sans
      # wqy-zenhei
      source-han-sans
      font-awesome

      corefonts
      liberation_ttf
      carlito
      caladea
    ];

    /*
      home.pointerCursor = {
      enable = true;
      gtk.enable = true;
      name = "Numix-Cursor";
      package = pkgs.numix-cursor-theme;
      size = 24;

      hyprcursor = {
        enable = true;
        size = 24;
      };
    };
    */

    fonts = {
      fontconfig = {
        enable = true;
        defaultFonts = {
          serif = ["Terminess Nerd Font" "DejaVu Serif" "Source Han Serif" "Noto Serif"];
          sansSerif = ["Terminess Nerd Font" "DejaVu Sans" "Source Han Sans" "Noto Sans"];
          monospace = ["Terminess Nerd Font Mono" "DejaVu Sans Mono" "Fira Code" "JetBrains Mono"];
          emoji = ["Noto Color Emoji"];
        };
      };
    };
    programs.kitty = {
      enable = true;
      extraConfig = ''
        background_opacity 0.75
      '';
    };
  };

  flake.homeModules."cosmic@config" = {
    config,
    lib,
    pkgs,
    ...
  }: let
    # RON value helpers (see cosmic-manager lib/types.nix).
    # opt v   -> Some(v) / None            tup v   -> (v...)
    # en V    -> V                         enV V l -> V(v...)
    # raw s   -> raw RON text              mapOf l -> { k: v, ... }
    opt = value: {
      __type = "optional";
      value = value;
    };
    tup = value: {
      __type = "tuple";
      value = value;
    };
    en = variant: {
      __type = "enum";
      variant = variant;
    };
    enV = variant: value: {
      __type = "enum";
      variant = variant;
      value = value;
    };
    raw = value: {
      __type = "raw";
      value = value;
    };
    mapOf = value: {
      __type = "map";
      value = value;
    };

    radius0 = tup [0.0 0.0 0.0 0.0];
    radius2 = tup [2.0 2.0 2.0 2.0];

    builderRadii = {
      radius_0 = radius0;
      radius_xs = radius2;
      radius_s = radius2;
      radius_m = radius2;
      radius_l = radius2;
      radius_xl = radius2;
    };

    builderSpacing = {
      space_none = 0;
      space_xxxs = 4;
      space_xxs = 4;
      space_xs = 8;
      space_s = 8;
      space_m = 16;
      space_l = 24;
      space_xl = 32;
      space_xxl = 48;
      space_xxxl = 64;
    };

    # ---------------------------------------------------------------------------
    # Built themes: com.system76.CosmicTheme.{Dark,Light} v2.
    # These are generated at runtime by `cosmic-ext-ctl build-theme` and are not
    # written by appearance.theme.{dark,light} (which target the .Builder
    # schemas), so they are declared verbatim via the generic configFile option.
    # ---------------------------------------------------------------------------
    darkTheme = {
      accent = {
        base = "#CABAB4FF";
        hover = "#B5A9A4FF";
        pressed = "#706865FF";
        selected = "#B5A9A4FF";
        selected_text = "#CABAB4FF";
        focus = "#CABAB4FF";
        divider = "#000000FF";
        on = "#000000FF";
        disabled = "#CABAB4FF";
        on_disabled = "#655D5AFF";
        border = "#CABAB4FF";
        disabled_border = "#CABAB480";
      };
      accent_button = {
        base = "#CABAB4FF";
        hover = "#B5A9A4FF";
        pressed = "#706865FF";
        selected = "#B5A9A4FF";
        selected_text = "#CABAB4FF";
        focus = "#CABAB4FF";
        divider = "#030303FF";
        on = "#030303FF";
        disabled = "#CABAB4FF";
        on_disabled = "#03030380";
        border = "#CABAB4FF";
        disabled_border = "#CABAB480";
      };
      background = {
        base = "#1B1B1BFF";
        component = {
          base = "#2E2E2EFF";
          hover = "#434343FF";
          pressed = "#585858FF";
          selected = "#434343FF";
          selected_text = "#CABAB4FF";
          focus = "#CABAB4FF";
          divider = "#C0C0C033";
          on = "#C0C0C0FF";
          disabled = "#2E2E2E80";
          on_disabled = "#C0C0C0A6";
          border = "#BEBEBEFF";
          disabled_border = "#BEBEBE80";
        };
        divider = "#444444FF";
        on = "#E7E7E7FF";
        small_widget = "#27272740";
      };
      button = {
        base = "#9E9E9E40";
        hover = "#63636366";
        pressed = "#2B2B2B9F";
        selected = "#63636366";
        selected_text = "#CABAB4FF";
        focus = "#CABAB4FF";
        divider = "#C0C0C033";
        on = "#C0C0C0FF";
        disabled = "#9E9E9E20";
        on_disabled = "#C0C0C0A6";
        border = "#BEBEBEFF";
        disabled_border = "#BEBEBE80";
      };
      corner_radii = {
        radius_0 = radius0;
        radius_xs = radius2;
        radius_s = radius2;
        radius_m = radius2;
        radius_l = radius2;
        radius_xl = radius2;
      };
      destructive = {
        base = "#FFA09AFF";
        hover = "#E0948FFF";
        pressed = "#8A5B58FF";
        selected = "#E0948FFF";
        selected_text = "#CABAB4FF";
        focus = "#CABAB4FF";
        divider = "#000000FF";
        on = "#000000FF";
        disabled = "#FFA09AFF";
        on_disabled = "#80504DFF";
        border = "#FFA09AFF";
        disabled_border = "#FFA09A80";
      };
      destructive_button = {
        base = "#FFA09AFF";
        hover = "#E0948FFF";
        pressed = "#8A5B58FF";
        selected = "#E0948FFF";
        selected_text = "#CABAB4FF";
        focus = "#CABAB4FF";
        divider = "#030303FF";
        on = "#000000FF";
        disabled = "#FFA09AFF";
        on_disabled = "#00000080";
        border = "#FFA09AFF";
        disabled_border = "#FFA09A80";
      };
      icon_button = {
        base = "#00000000";
        hover = "#63636333";
        pressed = "#16161680";
        selected = "#63636333";
        selected_text = "#CABAB4FF";
        focus = "#CABAB4FF";
        divider = "#BEBEBE33";
        on = "#BEBEBEFF";
        disabled = "#00000000";
        on_disabled = "#BEBEBEA6";
        border = "#BEBEBEFF";
        disabled_border = "#BEBEBE80";
      };
      link_button = {
        base = "#00000000";
        hover = "#00000000";
        pressed = "#00000000";
        selected = "#00000000";
        selected_text = "#CABAB4FF";
        focus = "#CABAB4FF";
        divider = "#CABAB433";
        on = "#CABAB4FF";
        disabled = "#00000000";
        on_disabled = "#655D5A80";
        border = "#BEBEBEFF";
        disabled_border = "#BEBEBE80";
      };
      primary = {
        base = "#272727FF";
        component = {
          base = "#363636FF";
          hover = "#4A4A4AFF";
          pressed = "#5E5E5EFF";
          selected = "#4A4A4AFF";
          selected_text = "#CABAB4FF";
          focus = "#CABAB4FF";
          divider = "#FFFFFF33";
          on = "#FFFFFFFF";
          disabled = "#36363680";
          on_disabled = "#FFFFFFA6";
          border = "#BEBEBEFF";
          disabled_border = "#BEBEBE80";
        };
        divider = "#525252FF";
        on = "#FFFFFFFF";
        small_widget = "#34343440";
      };
      secondary = {
        base = "#343434FF";
        component = {
          base = "#3B3B3BFF";
          hover = "#4F4F4FFF";
          pressed = "#626262FF";
          selected = "#4F4F4FFF";
          selected_text = "#CABAB4FF";
          focus = "#CABAB4FF";
          divider = "#D0D0D033";
          on = "#D0D0D0FF";
          disabled = "#3B3B3B80";
          on_disabled = "#D0D0D0A6";
          border = "#BEBEBEFF";
          disabled_border = "#BEBEBE80";
        };
        divider = "#515151FF";
        on = "#C7C7C7FF";
        small_widget = "#41414140";
      };
      shade = {
        red = 0.0;
        green = 0.0;
        blue = 0.0;
        alpha = 0.32;
      };
      spacing = {
        space_none = 0;
        space_xxxs = 4;
        space_xxs = 4;
        space_xs = 8;
        space_s = 8;
        space_m = 16;
        space_l = 24;
        space_xl = 32;
        space_xxl = 48;
        space_xxxl = 64;
      };
      success = {
        base = "#5EDB8CFF";
        hover = "#5FC384FF";
        pressed = "#3A7851FF";
        selected = "#5FC384FF";
        selected_text = "#CABAB4FF";
        focus = "#CABAB4FF";
        divider = "#000000FF";
        on = "#000000FF";
        disabled = "#5EDB8CFF";
        on_disabled = "#2F6E46FF";
        border = "#5EDB8CFF";
        disabled_border = "#5EDB8C80";
      };
      text_button = {
        base = "#00000000";
        hover = "#63636333";
        pressed = "#16161680";
        selected = "#63636333";
        selected_text = "#CABAB4FF";
        focus = "#CABAB4FF";
        divider = "#CABAB433";
        on = "#CABAB4FF";
        disabled = "#00000000";
        on_disabled = "#CABAB4A6";
        border = "#BEBEBEFF";
        disabled_border = "#BEBEBE80";
      };
      transparent_background = {
        base = "#1B1B1BC2";
        component = {
          base = "#2E2E2EC2";
          hover = "#424242C8";
          pressed = "#565656CE";
          selected = "#424242C8";
          selected_text = "#CABAB4FF";
          focus = "#CABAB4FF";
          divider = "#C0C0C033";
          on = "#C0C0C0FF";
          disabled = "#2E2E2E61";
          on_disabled = "#C0C0C0A6";
          border = "#BEBEBEFF";
          disabled_border = "#BEBEBE80";
        };
        divider = "#434343CE";
        on = "#E7E7E7FF";
        small_widget = "#27272740";
      };
      transparent_primary = {
        base = "#272727FF";
        component = {
          base = "#363636FF";
          hover = "#363636FF";
          pressed = "#363636FF";
          selected = "#363636FF";
          selected_text = "#CABAB4FF";
          focus = "#CABAB4FF";
          divider = "#CACACA33";
          on = "#CACACAFF";
          disabled = "#36363680";
          on_disabled = "#CACACAA6";
          border = "#BEBEBEFF";
          disabled_border = "#BEBEBE80";
        };
        divider = "#515151FF";
        on = "#F8F8F8FF";
        small_widget = "#34343440";
      };
      transparent_secondary = {
        base = "#343434FF";
        component = {
          base = "#3B3B3BFF";
          hover = "#4F4F4FFF";
          pressed = "#626262FF";
          selected = "#4F4F4FFF";
          selected_text = "#CABAB4FF";
          focus = "#CABAB4FF";
          divider = "#D0D0D033";
          on = "#D0D0D0FF";
          disabled = "#3B3B3B80";
          on_disabled = "#D0D0D0A6";
          border = "#BEBEBEFF";
          disabled_border = "#BEBEBE80";
        };
        divider = "#515151FF";
        on = "#C7C7C7FF";
        small_widget = "#41414140";
      };
      warning = {
        base = "#FFA37DFF";
        hover = "#E09678FF";
        pressed = "#8A5C49FF";
        selected = "#E09678FF";
        selected_text = "#CABAB4FF";
        focus = "#CABAB4FF";
        divider = "#000000FF";
        on = "#000000FF";
        disabled = "#FFA37DFF";
        on_disabled = "#80523FFF";
        border = "#FFA37DFF";
        disabled_border = "#FFA37D80";
      };
      warning_button = {
        base = "#FFA37DFF";
        hover = "#E09678FF";
        pressed = "#8A5C49FF";
        selected = "#E09678FF";
        selected_text = "#CABAB4FF";
        focus = "#CABAB4FF";
        divider = "#FFFFFFFF";
        on = "#000000FF";
        disabled = "#FFA37DFF";
        on_disabled = "#00000080";
        border = "#FFA37DFF";
        disabled_border = "#FFA37D80";
      };
      list_button = {
        base = "#00000000";
        hover = "#00000000";
        pressed = "#16161680";
        selected = "#00000000";
        selected_text = "#63D0DFFF";
        focus = "#63D0DFFF";
        divider = "#FFFFFF33";
        on = "#FFFFFFFF";
        disabled = "#00000000";
        on_disabled = "#FFFFFFA6";
        border = "#BEBEBEFF";
        disabled_border = "#BEBEBE80";
      };
    };

    lightTheme = {
      accent = {
        base = "#00525AFF";
        hover = "#14555CFF";
        pressed = "#5F888CFF";
        selected = "#14555CFF";
        selected_text = "#00525AFF";
        focus = "#00525AFF";
        divider = "#FFFFFFFF";
        on = "#FFFFFFFF";
        disabled = "#00525AFF";
        on_disabled = "#7FA8ACFF";
        border = "#00525AFF";
        disabled_border = "#00525A80";
      };
      accent_button = {
        base = "#00525AFF";
        hover = "#14555CFF";
        pressed = "#5F888CFF";
        selected = "#14555CFF";
        selected_text = "#00525AFF";
        focus = "#00525AFF";
        divider = "#DEDEDEFF";
        on = "#E1E1E1FF";
        disabled = "#00525AFF";
        on_disabled = "#E1E1E180";
        border = "#00525AFF";
        disabled_border = "#00525A80";
      };
      background = {
        base = "#D7D7D7FF";
        component = {
          base = "#F5F5F5FF";
          hover = "#F6F6F6FF";
          pressed = "#C4C4C4FF";
          selected = "#F6F6F6FF";
          selected_text = "#00525AFF";
          focus = "#00525AFF";
          divider = "#27272733";
          on = "#272727FF";
          disabled = "#F5F5F580";
          on_disabled = "#272727A6";
          border = "#161616FF";
          disabled_border = "#16161680";
        };
        divider = "#B0B0B0FF";
        on = "#121212FF";
        small_widget = "#CACACA40";
      };
      button = {
        base = "#2E2E2E40";
        hover = "#2B2B2B66";
        pressed = "#6868689F";
        selected = "#2B2B2B66";
        selected_text = "#00525AFF";
        focus = "#00525AFF";
        divider = "#27272733";
        on = "#272727FF";
        disabled = "#2E2E2E20";
        on_disabled = "#272727A6";
        border = "#161616FF";
        disabled_border = "#16161680";
      };
      corner_radii = {
        radius_0 = radius0;
        radius_xs = radius2;
        radius_s = radius2;
        radius_m = radius2;
        radius_l = radius2;
        radius_xl = radius2;
      };
      destructive = {
        base = "#890418FF";
        hover = "#811727FF";
        pressed = "#A3616BFF";
        selected = "#811727FF";
        selected_text = "#00525AFF";
        focus = "#00525AFF";
        divider = "#FFFFFFFF";
        on = "#FFFFFFFF";
        disabled = "#890418FF";
        on_disabled = "#C4828BFF";
        border = "#890418FF";
        disabled_border = "#89041880";
      };
      destructive_button = {
        base = "#890418FF";
        hover = "#811727FF";
        pressed = "#A3616BFF";
        selected = "#811727FF";
        selected_text = "#00525AFF";
        focus = "#00525AFF";
        divider = "#DEDEDEFF";
        on = "#FFFFFFFF";
        disabled = "#890418FF";
        on_disabled = "#FFFFFF80";
        border = "#890418FF";
        disabled_border = "#89041880";
      };
      icon_button = {
        base = "#00000000";
        hover = "#63636333";
        pressed = "#BEBEBE80";
        selected = "#63636333";
        selected_text = "#00525AFF";
        focus = "#00525AFF";
        divider = "#16161633";
        on = "#161616FF";
        disabled = "#00000000";
        on_disabled = "#161616A6";
        border = "#161616FF";
        disabled_border = "#16161680";
      };
      link_button = {
        base = "#00000000";
        hover = "#00000000";
        pressed = "#00000000";
        selected = "#00000000";
        selected_text = "#00525AFF";
        focus = "#00525AFF";
        divider = "#00525A33";
        on = "#00525AFF";
        disabled = "#00000000";
        on_disabled = "#00292D80";
        border = "#161616FF";
        disabled_border = "#16161680";
      };
      primary = {
        base = "#EBEBEBFF";
        component = {
          base = "#DADADAFF";
          hover = "#DEDEDEFF";
          pressed = "#E2E2E2FF";
          selected = "#DEDEDEFF";
          selected_text = "#00525AFF";
          focus = "#00525AFF";
          divider = "#0B0B0B33";
          on = "#0B0B0BFF";
          disabled = "#DADADA80";
          on_disabled = "#0B0B0BA6";
          border = "#161616FF";
          disabled_border = "#16161680";
        };
        divider = "#BCBCBCFF";
        on = "#000000FF";
        small_widget = "#DDDDDD40";
      };
      secondary = {
        base = "#FCFCFCFF";
        component = {
          base = "#F5F5F5FF";
          hover = "#F6F6F6FF";
          pressed = "#F7F7F7FF";
          selected = "#F6F6F6FF";
          selected_text = "#00525AFF";
          focus = "#00525AFF";
          divider = "#27272733";
          on = "#272727FF";
          disabled = "#F5F5F580";
          on_disabled = "#272727A6";
          border = "#161616FF";
          disabled_border = "#16161680";
        };
        divider = "#D2D2D2FF";
        on = "#2C2C2CFF";
        small_widget = "#EEEEEE40";
      };
      shade = {
        red = 0.0;
        green = 0.0;
        blue = 0.0;
        alpha = 0.08;
      };
      spacing = {
        space_none = 0;
        space_xxxs = 4;
        space_xxs = 4;
        space_xs = 8;
        space_s = 8;
        space_m = 16;
        space_l = 24;
        space_xl = 32;
        space_xxl = 48;
        space_xxxl = 64;
      };
      success = {
        base = "#00572CFF";
        hover = "#145937FF";
        pressed = "#5F8A75FF";
        selected = "#145937FF";
        selected_text = "#00525AFF";
        focus = "#00525AFF";
        divider = "#FFFFFFFF";
        on = "#FFFFFFFF";
        disabled = "#00572CFF";
        on_disabled = "#7FAB95FF";
        border = "#00572CFF";
        disabled_border = "#00572C80";
      };
      text_button = {
        base = "#00000000";
        hover = "#63636333";
        pressed = "#BEBEBE80";
        selected = "#63636333";
        selected_text = "#00525AFF";
        focus = "#00525AFF";
        divider = "#00525A33";
        on = "#00525AFF";
        disabled = "#00000000";
        on_disabled = "#00525AA6";
        border = "#161616FF";
        disabled_border = "#16161680";
      };
      transparent_background = {
        base = "#D7D7D7C2";
        component = {
          base = "#F5F5F5C2";
          hover = "#EFEFEFC8";
          pressed = "#EBEBEBCE";
          selected = "#EFEFEFC8";
          selected_text = "#00525AFF";
          focus = "#00525AFF";
          divider = "#27272733";
          on = "#272727FF";
          disabled = "#F5F5F561";
          on_disabled = "#272727A6";
          border = "#161616FF";
          disabled_border = "#16161680";
        };
        divider = "#A5A5A5CE";
        on = "#121212FF";
        small_widget = "#CACACA40";
      };
      transparent_primary = {
        base = "#EBEBEBFF";
        component = {
          base = "#DADADAFF";
          hover = "#DADADAFF";
          pressed = "#DADADAFF";
          selected = "#DADADAFF";
          selected_text = "#00525AFF";
          focus = "#00525AFF";
          divider = "#14141433";
          on = "#141414FF";
          disabled = "#DADADA80";
          on_disabled = "#141414A6";
          border = "#161616FF";
          disabled_border = "#16161680";
        };
        divider = "#C2C2C2FF";
        on = "#202020FF";
        small_widget = "#DDDDDD40";
      };
      transparent_secondary = {
        base = "#FCFCFCFF";
        component = {
          base = "#F5F5F5FF";
          hover = "#F6F6F6FF";
          pressed = "#F7F7F7FF";
          selected = "#F6F6F6FF";
          selected_text = "#00525AFF";
          focus = "#00525AFF";
          divider = "#27272733";
          on = "#272727FF";
          disabled = "#F5F5F580";
          on_disabled = "#272727A6";
          border = "#161616FF";
          disabled_border = "#16161680";
        };
        divider = "#D2D2D2FF";
        on = "#2C2C2CFF";
        small_widget = "#EEEEEE40";
      };
      warning = {
        base = "#792C00FF";
        hover = "#753714FF";
        pressed = "#9B755FFF";
        selected = "#753714FF";
        selected_text = "#00525AFF";
        focus = "#00525AFF";
        divider = "#FFFFFFFF";
        on = "#FFFFFFFF";
        disabled = "#792C00FF";
        on_disabled = "#BC967FFF";
        border = "#792C00FF";
        disabled_border = "#792C0080";
      };
      warning_button = {
        base = "#792C00FF";
        hover = "#753714FF";
        pressed = "#9B755FFF";
        selected = "#753714FF";
        selected_text = "#00525AFF";
        focus = "#00525AFF";
        divider = "#000000FF";
        on = "#FFFFFFFF";
        disabled = "#792C00FF";
        on_disabled = "#FFFFFF80";
        border = "#792C00FF";
        disabled_border = "#792C0080";
      };
    };

    wallpapersDir = "${config.home.homeDirectory}/Pictures/Wallpapers";

    # Shared values for the two panels. Written verbatim via the generic
    # `configFile` option because the typed `panels` option cannot express the
    # legacy `autohide` enum value `OnOverlap` (its autohide option is
    # optional-of-struct).
    panelCommon = {
      anchor_gap = false;
      autohide = raw "OnOverlap";
      autohide_behavior = {
        handle_size = 4;
        transition_time = 200;
        unhide_delay = 200;
        wait_time = 1000;
      };
      autohover_delay_ms = opt 500;
      background = en "ThemeDefault";
      border_width = 0.0;
      exclusive_zone = false;
      keep_style_on_maximize = false;
      keyboard_interactivity = raw "OnDemand";
      layer = raw "Top";
      margin = 0;
      opacity = 1.0;
      output = en "All";
      padding = 0;
      padding_overlap = 0.5;
      size_center = opt null;
      size_wings = opt null;
      spacing = 0;
    };
  in {
    # ---------------------------------------------------------------------------
    # cosmic-manager: recreates every key exported in /mnt/cosmic/ (122 keys).
    # See MAPPING.md for the complete key-by-key mapping.
    # ---------------------------------------------------------------------------
    wayland.desktopManager.cosmic.enable = true;

    # --- com.system76.CosmicAppList v1 ---------------------------------------
    imports = [
      #inputs.cosmic-manager.homeManagerModules.default
      inputs.cosmic-manager.homeManagerModules.cosmic-manager
    ];

    wayland.desktopManager.cosmic.applets.app-list.settings = {
      enable_drag_source = true;
      favorites = [
        "librewolf"
        "code"
        "steam"
        "com.system76.CosmicFiles"
        "com.system76.CosmicEdit"
        "com.system76.CosmicTerm"
        "com.system76.CosmicSettings"
      ];
      filter_top_levels = opt null;
    };

    # --- com.system76.CosmicAppletTime v1 ------------------------------------
    /*
      wayland.desktopManager.cosmic.applets.time.settings = {
      first_day_of_week = 0;
      military_time = true;
    };
    */

    # --- com.system76.CosmicBackground v1 ------------------------------------
    /*
      wayland.desktopManager.cosmic.wallpapers = [
      {
        output = "all";
        source = enV "Path" ["${wallpapersDir}/gargantua-black-3840x2160-9621.jpg"];
        filter_by_theme = true;
        rotation_frequency = 300;
        filter_method = en "Lanczos";
        scaling_mode = en "Zoom";
        sampling_method = en "Alphanumeric";
      }
    ];
    */

    # --- com.system76.CosmicComp v1 ------------------------------------------
    wayland.desktopManager.cosmic.compositor = {
      accessibility_zoom = {
        start_on_login = false;
        show_overlay = false;
        increment = 50;
        view_moves = en "Continuously";
        enable_mouse_zoom_shortcuts = true;
      };
      appearance_settings = {
        clip_floating_windows = true;
        clip_tiled_windows = true;
        shadow_tiled_windows = false;
      };
      autotile = true;
      #autotile_behavior = en "PerWorkspace";
      #descale_xwayland = false;
      #pinned_workspaces = [];
      /*
        xkb_config = {
        rules = "";
        model = "pc104";
        layout = "us,ru";
        variant = "";
        options = opt "grp:alt_shift_toggle";
        repeat_delay = 600;
        repeat_rate = 25;
      };
      */
    };

    # --- com.system76.CosmicFiles v1 -----------------------------------------
    # Applications (unlike applets) require an explicit `enable` flag.
    /*
      programs.cosmic-files.enable = true;
    programs.cosmic-files.settings = {
      show_details = false;
      tab = {
        folders_first = true;
        icon_sizes = {
          grid = 100;
          list = 100;
        };
        show_hidden = false;
        single_click = false;
        view = en "Grid";
      };
    };
    */

    # --- com.system76.CosmicIdle v1 ------------------------------------------
    /*
      wayland.desktopManager.cosmic.idle = {
      suspend_on_ac_time = opt null;
    };
    */

    # --- com.system76.CosmicPanel{,.Dock,.Panel} v1 ---------------------------
    # The typed `panels` option cannot express the legacy `autohide` enum
    # value `OnOverlap` (its autohide option is optional-of-struct), so all
    # three panel schemas are written verbatim via the generic `configFile`
    # option. The list schema's `entries` order matches the export.

    wayland.desktopManager.cosmic.configFile."com.system76.CosmicPanel" = {
      version = 1;
      entries.entries = ["Panel" "Dock"];
    };

    wayland.desktopManager.cosmic.configFile."com.system76.CosmicPanel.Panel" = {
      version = 1;
      entries =
        panelCommon
        // {
          name = "Panel";
          anchor = en "Top";
          border_radius = 0;
          expand_to_edges = true;
          plugins_center = opt ["com.system76.CosmicAppletTime"];
          plugins_wings =
            opt
            (tup [
              [
                "com.system76.CosmicPanelWorkspacesButton"
                "com.system76.CosmicPanelAppButton"
              ]
              [
                "com.system76.CosmicAppletInputSources"
                "com.system76.CosmicAppletStatusArea"
                "com.system76.CosmicAppletA11y"
                "com.system76.CosmicAppletTiling"
                "com.system76.CosmicAppletAudio"
                "com.system76.CosmicAppletBluetooth"
                "com.system76.CosmicAppletNetwork"
                "com.system76.CosmicAppletBattery"
                "com.system76.CosmicAppletNotifications"
                "com.system76.CosmicAppletPower"
              ]
            ]);
          size = en "XS";
        };
    };

    wayland.desktopManager.cosmic.configFile."com.system76.CosmicPanel.Dock" = {
      version = 1;
      entries =
        panelCommon
        // {
          name = "Dock";
          anchor = en "Bottom";
          border_radius = 2;
          expand_to_edges = false;
          plugins_center = opt [
            "com.system76.CosmicPanelLauncherButton"
            "com.system76.CosmicPanelWorkspacesButton"
            "com.system76.CosmicPanelAppButton"
            "com.system76.CosmicAppList"
            "com.system76.CosmicAppletMinimize"
          ];
          plugins_wings = opt (tup [[] []]);
          size = en "L";
        };
    };

    # --- com.system76.CosmicSettings.Shortcuts v1 ----------------------------
    # Key strings use the modifier order from the export so the generated
    # `modifiers` lists match (parseShortcuts preserves order).
    wayland.desktopManager.cosmic.shortcuts = [
      {
        key = "Super+t";
        action = en "Disable";
      }
      {
        key = "Super+Shift+r";
        action = en "Disable";
      }
      {
        key = "Super+Ctrl+Alt+Right";
        action = en "Disable";
      }
      {
        key = "Super+Shift+l";
        action = en "Disable";
      }
      {
        key = "Super+XF86LaunchA";
        action = en "Disable";
      }
      {
        key = "Super+Return";
        action = enV "System" [(en "Terminal")];
      }
      {
        key = "Super+Ctrl+Left";
        action = en "Disable";
      }
      {
        key = "Super+Alt+Shift+j";
        action = en "Disable";
      }
      {
        key = "Super+Shift+Escape";
        action = en "Disable";
      }
      {
        key = "Super+Alt+Shift+Left";
        action = en "Disable";
      }
      {
        key = "Super+Ctrl+Right";
        action = en "Disable";
      }
      {
        key = "Super+h";
        action = en "Disable";
      }
      {
        key = "Super+Shift+k";
        action = en "Disable";
      }
      {
        key = "Super+Ctrl+j";
        action = en "Disable";
      }
      {
        key = "Super+Ctrl+Up";
        action = en "Disable";
      }
      {
        key = "Super+slash";
        action = en "Disable";
      }
      {
        key = "Super+Alt+Shift+k";
        action = en "Disable";
      }
      {
        key = "Super+k";
        action = en "Disable";
      }
      {
        key = "Super+Ctrl+Shift+l";
        action = en "Disable";
      }
      {
        key = "Super+Ctrl+Shift+k";
        action = en "Disable";
      }
      {
        key = "Super+Ctrl+Shift+Left";
        action = en "MoveToPreviousWorkspace";
      }
      {
        key = "Super+Ctrl+k";
        action = en "Disable";
      }
      {
        key = "Super";
        action = enV "System" [(en "WorkspaceOverview")];
      }
      {
        key = "Super+Ctrl+Down";
        action = en "Disable";
      }
      {
        key = "Super+p";
        action = en "ToggleSticky";
      }
      {
        key = "XF86LaunchA";
        action = en "Disable";
      }
      {
        key = "Super+q";
        action = enV "System" [(en "WebBrowser")];
      }
      {
        key = "Super+f";
        action = en "Maximize";
      }
      {
        key = "Super+Alt+Shift+l";
        action = en "Disable";
      }
      {
        key = "Super+Ctrl+l";
        action = en "Disable";
      }
      {
        key = "Super+Alt+Shift+Up";
        action = en "Disable";
      }
      {
        key = "Super+Alt+s";
        action = en "Disable";
      }
      {
        key = "Super+Shift+f";
        action = en "Fullscreen";
      }
      {
        key = "Super+Escape";
        action = en "Close";
      }
      {
        key = "Super+a";
        action = en "Disable";
      }
      {
        key = "Super+b";
        action = en "Disable";
      }
      {
        key = "Super+comma";
        action = en "Disable";
      }
      {
        key = "Super+Shift+j";
        action = en "Disable";
      }
      {
        key = "Super+Alt+Shift+h";
        action = en "Disable";
      }
      {
        key = "Super+l";
        action = enV "System" [(en "LockScreen")];
      }
      {
        key = "Super+c";
        action = enV "System" [(en "HomeFolder")];
      }
      {
        key = "Super+Alt+Shift+Right";
        action = en "Disable";
      }
      {
        key = "Super+r";
        action = enV "System" [(en "AppLibrary")];
      }
      {
        key = "Super+Alt+Shift+Down";
        action = en "Disable";
      }
      {
        key = "Super+Prior";
        action = enV "System" [(en "Screenshot")];
      }
      {
        key = "Super+Right";
        action = enV "Focus" [(en "Right")];
      }
      {
        key = "Ctrl+Shift+l";
        action = enV "System" [(en "LogOut")];
      }
      {
        key = "Super+Ctrl+Shift+j";
        action = en "Disable";
      }
      {
        key = "Alt+F4";
        action = en "Disable";
      }
      {
        key = "Super+Shift+h";
        action = en "Disable";
      }
      {
        key = "Super+F11";
        action = en "Disable";
      }
      {
        key = "Super+v";
        action = en "ToggleWindowFloating";
      }
      {
        key = "Super+period";
        action = en "Disable";
      }
      {
        key = "Super+w";
        action = en "Disable";
      }
      {
        key = "Super+Ctrl+h";
        action = en "Disable";
      }
      {
        key = "Super+g";
        action = en "Disable";
      }
      {
        key = "Super+s";
        action = en "Disable";
      }
      {
        key = "Super+Ctrl+Shift+h";
        action = en "Disable";
      }
      {
        key = "Super+m";
        action = en "Disable";
      }
    ];

    wayland.desktopManager.cosmic.systemActions = mapOf [
      {
        key = "Terminal";
        value = "cosmic-term";
      }
    ];

    # --- com.system76.CosmicSettings.Wallpaper v1 ----------------------------
    # Settings UI state; no dedicated cosmic-manager option -> generic file.
    /*
      wayland.desktopManager.cosmic.configFile."com.system76.CosmicSettings.Wallpaper" = {
      version = 1;
      entries."custom-images" = [
        "${wallpapersDir}/gargantua-black-3840x2160-9621.jpg"
      ];
    };
    */

    # --- com.system76.CosmicSettings.WindowRules v1 --------------------------
    # No dedicated cosmic-manager option -> generic file.
    /*
      wayland.desktopManager.cosmic.configFile."com.system76.CosmicSettings.WindowRules" = {
      version = 1;
      entries."tiling_exception_custom" = [
        {
          enabled = true;
          appid = ".*";
          title = ".*Exploration Buddy.*";
        }
      ];
    };
    */

    # --- com.system76.CosmicTheme.{Dark,Light}.Builder v2 --------------------
    # (The .Builder schemas are auto-mapped by appearance.theme.{dark,light}.)
    /*
      wayland.desktopManager.cosmic.appearance.theme.dark = {
      accent = opt {
        red = 0.79215693;
        green = 0.7294118;
        blue = 0.7058824;
      };
      corner_radii = builderRadii;
      spacing = builderSpacing;
    };

    # The light Builder export has no `accent` key, so it is not set.
    wayland.desktopManager.cosmic.appearance.theme.light = {
      corner_radii = builderRadii;
      spacing = builderSpacing;
    };
    */

    # --- com.system76.CosmicTheme.{Dark,Light} v2 ----------------------------
    # Built themes: declared verbatim via the generic file option (see note
    # above the definitions).

    wayland.desktopManager.cosmic.configFile."com.system76.CosmicTheme.Dark" = {
      version = 2;
      entries = darkTheme;
    };

    wayland.desktopManager.cosmic.configFile."com.system76.CosmicTheme.Light" = {
      version = 2;
      entries = lightTheme;
    };

    # --- com.system76.CosmicTk v1 --------------------------------------------
    wayland.desktopManager.cosmic.appearance.toolkit = {
      header_size = en "Compact";
      # icon_theme = "Numix-Circle";
      interface_density = en "Compact";
      interface_font = {
        family = "Terminess Nerd Font Propo";
        weight = en "Normal";
        stretch = en "Normal";
        style = en "Normal";
      };
      monospace_font = {
        family = "Terminess Nerd Font Mono";
        weight = en "Normal";
        stretch = en "Normal";
        style = en "Normal";
      };
    };

    home.packages = [
      # Icon theme
      pkgs.numix-icon-theme-circle

      # Nerd Fonts (overridden to only build/install Terminus to save space)
      pkgs.nerd-fonts.terminess-ttf
    ];
  };
}
