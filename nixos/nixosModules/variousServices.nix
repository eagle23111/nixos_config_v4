{...}: {
  flake.nixosModules.variousServices = {...}: {
    services = {
      pipewire = {
        enable = true;
        pulse.enable = true;
      };
      timesyncd.enable = true;
      openssh = {
        enable = true;
        settings.PermitRootLogin = "no";
      };
      xserver = {
        xkb = {
          layout = "us,ru";
          options = "grp:alt_shift_toggle";
        };
      };
    };
    networking = {
      firewall = {
        enable = true;
        extraInputRules = ''
          # Allow ALL traffic from local network
          ip saddr 192.168.0.0/16 accept
          ip6 saddr fd00::/8 accept
          ip6 saddr fe80::/10 accept
        '';
      };
    };
    networking.networkmanager.enable = true;
    hardware.bluetooth.enable = true;
    services.usbmuxd.enable = true;
  };
}
