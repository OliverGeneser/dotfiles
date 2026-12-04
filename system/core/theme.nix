{
  self,
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
let
  inherit (pkgs.stdenv.hostPlatform) system;
  cfg = config.custom.wallpaperRandomizer;

  wallpapers = map (n: self.packages.${system}.wallpapers."gfda_${toString n}-black_5120x2880") [
    34
    40
    45
    63
    72
    91
    155
    162
    172
    189
    192
    203
    205
    207
    208
    210
    212
    215
    230
    242
  ];

  wallpaperRandomizer = pkgs.writeShellApplication {
    name = "wallpaperRandomizer";
    runtimeInputs = [
      config.programs.hyprland.package
      pkgs.jq
    ];
    text = ''
      wallpapers=(${toString wallpapers})
      wallpaper=''${wallpapers[RANDOM % ''${#wallpapers[@]}]}

      mapfile -t monitors < <(hyprctl monitors -j | jq -r '.[].name')
      for m in "''${monitors[@]}"; do
        hyprctl hyprpaper wallpaper "$m, $wallpaper, contain"
      done
    '';
  };
in
{
  imports = [
    inputs.stylix.nixosModules.stylix
  ];

  options.custom.wallpaperRandomizer.enable = lib.mkEnableOption ''
    a random hyprpaper wallpaper every 15 minutes. When disabled, hyprpaper is
    not started and Hyprland's built-in default wallpaper is shown instead
  '';

  config = {
    environment.systemPackages = lib.mkIf cfg.enable [ wallpaperRandomizer ];
    fonts = {
      enableDefaultPackages = false;
      fontDir.enable = true;
      packages = with pkgs; [
        fira
        fira-go
        noto-fonts-color-emoji
        source-serif
        ubuntu-classic
        open-sans

        # microsoft
        corefonts

        liberation_ttf
        helvetica-neue-lt-std

        # icon fonts
        material-symbols

        # sans serif
        roboto
        (google-fonts.override { fonts = [ "Inter" ]; })

        # monospace
        nerd-fonts.jetbrains-mono
        nerd-fonts.symbols-only
        nerd-fonts.fira-code

        geist-font
      ];

      fontconfig = {
        antialias = true;
        defaultFonts = {
          serif = [ "Source Serif" ];
          sansSerif = [
            "Fira Sans"
            "FiraGO"
          ];
          monospace = [
            "FiraMono Nerd Font"
            "SauceCodePro Nerd Font Mono"
          ];
          emoji = [ "Noto Color Emoji" ];
        };
        enable = true;
        hinting = {
          autohint = false;
          enable = true;
          style = "slight";
        };
        subpixel = {
          rgba = "rgb";
          lcdfilter = "light";
        };
      };
    };

    stylix = {
      enable = true;
      autoEnable = true;
      base16Scheme = "${pkgs.base16-schemes}/share/themes/catppuccin-mocha.yaml";
      homeManagerIntegration.autoImport = false;
      homeManagerIntegration.followSystem = false;

      image = self.packages.${pkgs.stdenv.hostPlatform.system}.wallpapers.gfda_40-black_5120x2880;

      cursor = {
        name = "Bibata-Modern-Classic";
        package = pkgs.bibata-cursors;
        size = 24;
      };

      fonts = {
        sizes = {
          terminal = 14;
          applications = 12;
          popups = 12;
        };

        serif = {
          name = "Source Serif";
          package = pkgs.source-serif;
        };

        sansSerif = {
          name = "Noto Sans";
          package = pkgs.noto-fonts;
        };

        monospace = {
          package = pkgs.nerd-fonts.fira-mono;
          name = "FiraMono Nerd Font";
        };

        emoji = {
          package = pkgs.noto-fonts-color-emoji;
          name = "Noto Color Emoji";
        };
      };
    };

    # Runs in the user's session so hyprctl can reach Hyprland's and hyprpaper's
    # sockets (UWSM exports HYPRLAND_INSTANCE_SIGNATURE to the user manager).
    # Tied to hyprpaper.service so it only runs on hosts that enable hyprpaper.
    systemd.user = lib.mkIf cfg.enable {
      services.wallpaperRandomizer = {
        description = "Set random desktop background using hyprpaper";
        wantedBy = [ "hyprpaper.service" ];
        after = [ "hyprpaper.service" ];
        partOf = [ "hyprpaper.service" ];
        unitConfig.ConditionEnvironment = "HYPRLAND_INSTANCE_SIGNATURE";

        serviceConfig = {
          Type = "oneshot";
          ExecStart = lib.getExe wallpaperRandomizer;
          IOSchedulingClass = "idle";
          # hyprpaper's IPC socket may not be up yet right after it starts.
          Restart = "on-failure";
          RestartSec = 2;
        };
      };

      timers.wallpaperRandomizer = {
        description = "Set random desktop background using hyprpaper on an interval";
        wantedBy = [ "hyprpaper.service" ];
        partOf = [ "hyprpaper.service" ];
        timerConfig = {
          # OnUnitActiveSec alone never fires if the service has not run yet.
          OnActiveSec = "15min";
          OnUnitActiveSec = "15min";
        };
      };
    };
  };
}
