{
  pkgs,
  inputs,
  osConfig,
  ...
}:
{
  services.hyprpaper = {
    # Only needed for the wallpaper randomizer; without it Hyprland shows its
    # own default wallpaper (misc.force_default_wallpaper).
    enable = osConfig.custom.wallpaperRandomizer.enable;
    package = inputs.hyprpaper.packages.${pkgs.stdenv.hostPlatform.system}.default;

    settings = {
      ipc = "on";
      splash = false;
      splash_offset = 2;
    };
  };
}
