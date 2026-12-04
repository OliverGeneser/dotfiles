{
  self,
  config,
  inputs,
  osConfig,
  pkgs,
  ...
}:
{
  imports = [
    ./headless.nix
    ./terminal
    inputs.nix-index-db.homeModules.nix-index
    inputs.tailray.homeManagerModules.default
    inputs.sops-nix.homeManagerModules.sops
    inputs.stylix.homeModules.stylix
  ];

  programs.nix-index = {
    enable = true;
    enableZshIntegration = true;
  };

  sops = {
    age = {
      generateKey = true;
      keyFile = "/home/${config.home.username}/.config/sops/age/keys.txt";
      sshKeyPaths = [ "/home/${config.home.username}/.ssh/id_ed25519" ];
    };

    defaultSymlinkPath = "/run/user/1000/secrets";
    defaultSecretsMountPoint = "/run/user/1000/secrets.d";
  };

  # let HM manage itself when in standalone mode
  programs.home-manager.enable = true;

  systemd.user.startServices = "sd-switch";

  home.packages = with pkgs; [
    nix-output-monitor
    nvd
    nix-init
  ];

  # stylix still sets the renamed `programs.rofi.font`, so set the new option
  # directly instead.
  programs.rofi.settings.font =
    with config.stylix.fonts;
    "${monospace.name} ${toString sizes.popups}";

  stylix = {
    # Follow the system: theme.nix (and so stylix) is desktop-only, which keeps
    # fonts and wallpapers out of thor. The module stays imported so other
    # modules can still set stylix.targets.*.
    enable = osConfig.stylix.enable or false;
    autoEnable = true;

    # `home-manager.useGlobalPkgs` makes home-manager ignore `nixpkgs.overlays`,
    # so stylix's overlay-based targets are inert here and only produce an
    # eval warning. The system-level stylix module still applies them.
    overlays.enable = false;

    targets.rofi.fonts.enable = false;

    base16Scheme = "${pkgs.base16-schemes}/share/themes/catppuccin-mocha.yaml";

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
}
