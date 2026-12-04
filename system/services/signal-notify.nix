{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib) mkOption types;
  cfg = config.custom.signal;

  # Drop-in signal-cli that always runs as cfg.user. Root callers (smartd,
  # ZED, the snapraid runner, systemd services) would otherwise write
  # root-owned files into the user's signal-cli data dir.
  cli = pkgs.writeShellApplication {
    name = "signal-cli";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.util-linux
    ];
    text = ''
      if [ "$(id -u)" -eq 0 ]; then
        exec runuser -u ${cfg.user} -- ${lib.getExe pkgs.signal-cli} "$@"
      fi
      exec ${lib.getExe pkgs.signal-cli} "$@"
    '';
  };

  notify = pkgs.writeShellApplication {
    name = "signal-notify";
    text = ''
      # Usage: <message on stdin> | signal-notify [title]
      # Sends the message to the server alert group.
      message="$(cat)"
      if [ "$#" -gt 0 ]; then
        message="$1"$'\n\n'"$message"
      fi
      printf '%s\n' "$message" |
        ${lib.getExe cli} --config ${lib.escapeShellArg cfg.configDir} \
          send -g ${lib.escapeShellArg cfg.groupId} --message-from-stdin
    '';
  };
in
{
  options.custom.signal = {
    user = mkOption {
      type = types.str;
      default = config.custom.user.name;
      description = "User that owns the signal-cli account; signal-cli always runs as this user.";
    };
    configDir = mkOption {
      type = types.str;
      default = "/home/${cfg.user}/.local/share/signal-cli";
      description = "signal-cli data directory.";
    };
    groupId = mkOption {
      type = types.str;
      default = "TO+DykH3guaqDHrFpJzM1QUQzSAfqBsEIgwVKrP74rQ=";
      description = "Signal group that receives server alerts.";
    };
    cli = mkOption {
      type = types.package;
      default = cli;
      readOnly = true;
      description = "signal-cli wrapper that runs as `user`, also when called by root.";
    };
    notify = mkOption {
      type = types.package;
      default = notify;
      readOnly = true;
      description = "`signal-notify [title]`: sends stdin to `groupId`.";
    };
  };

  config = {
    environment.systemPackages = [
      cfg.cli
      cfg.notify
    ];

    # Root used to run signal-cli against this directory; hand any files it
    # created back to the user.
    systemd.tmpfiles.rules = [ "Z ${cfg.configDir} - ${cfg.user} users - -" ];
  };
}
