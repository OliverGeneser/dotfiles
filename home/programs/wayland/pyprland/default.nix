{ pkgs, lib, ... }: {
  home = {
    packages = with pkgs; [ pyprland ];
  };

  xdg.configFile."pypr/config.toml".source = ./config.toml;

  # Upstream provides a systemd user unit; use it instead of launching the
  # daemon from Hyprland's autostart.
  systemd.user.services.pyprland = {
    Unit = {
      Description = "Starts pyprland daemon";
      After = [ "graphical-session.target" ];
      Wants = [ "graphical-session.target" ];
      PartOf = [ "graphical-session.target" ];
      StartLimitIntervalSec = 600;
      StartLimitBurst = 5;
    };
    Service = {
      Type = "simple";
      ExecStart = lib.getExe pkgs.pyprland;
      Restart = "always";
      RestartSec = 2;
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
