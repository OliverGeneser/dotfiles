{
  inputs,
  lib,
  pkgs,
  ...
}:
{
  imports = [ inputs.vicinae.homeManagerModules.default ];

  programs.vicinae = {
    enable = true;
    systemd = {
      enable = true; # default: false
      autoStart = true; # default: true (if systemd.enable is true)
      environment = {
        USE_LAYER_SHELL = 1;
      };
    };

    # Toggle is bound in Hyprland (SUPER + SPACE); disable Vicinae's own
    # default alt+space grab so it does not conflict with Hex dictation.
    settings.global_shortcuts.toggle = "";

    extensions = with inputs.vicinae-extensions.packages.${pkgs.stdenv.hostPlatform.system}; [
      # bluetooth
      nix
      power-profile
      wifi-commander
    ];
  };
}
