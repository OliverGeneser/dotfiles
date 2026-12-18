{
  config,
  lib,
  pkgs,
  ...
}:
let
  # Containers pinned as tag@digest never update themselves. Collect them so
  # the check below stays in sync with the container configs automatically.
  pinned = lib.filterAttrs (
    _: c: lib.hasInfix "@sha256:" (c.image or "")
  ) config.virtualisation.oci-containers.containers;

  perImageChecks = lib.concatStringsSep "\n" (
    lib.mapAttrsToList (
      name: c:
      let
        parts = lib.splitString "@" c.image;
        ref = builtins.elemAt parts 0;
        pin = builtins.elemAt parts 1;
      in
      ''
        if current="$(skopeo inspect --format '{{.Digest}}' "docker://${ref}")"; then
          if [ "$current" != "${pin}" ]; then
            printf -v report '%s${name}: ${ref}\npinned: ${pin}\nlatest: %s\n\n' "$report" "$current"
          fi
        else
          # Transient registry/network failure: log for the journal and retry
          # tomorrow instead of alerting.
          echo "check failed for ${name} (${ref})"
        fi
      ''
    ) pinned
  );

  check = pkgs.writeShellApplication {
    name = "podman-pinned-image-check";
    runtimeInputs = [ pkgs.skopeo ];
    text = ''
      report=""
      ${perImageChecks}
      if [ -n "$report" ]; then
        {
          printf 'Container image updates available on ${config.networking.hostName}\n\n'
          printf '%s' "$report"
          printf 'Bump the pins and rebuild.\n'
        } | ${lib.getExe config.custom.signal.notify}
      fi
    '';
  };
in
{
  virtualisation = {
    containers.enable = true;

    podman = {
      enable = true;

      # No rootful /run/docker.sock: access to it is root-equivalent. Docker
      # API tools use the rootless per-user socket instead (podman.socket in
      # the user manager, DOCKER_HOST set in home/terminal/programs/podman.nix).
      dockerSocket.enable = false;
      dockerCompat = !config.virtualisation.docker.enable;
      defaultNetwork.settings = {
        dns_enabled = true;
      };
      autoPrune = {
        enable = true;
        flags = [ "--all" ];
      };
    };
  };

  # Digest pins never update themselves, so diff each pin against the
  # registry daily and alert via Signal when something is stale. Updates stay
  # deliberate (bump pin, rebuild) instead of unattended migrations.
  # Only defined where pinned containers exist, so hosts without the
  # server-only signal-notify module still evaluate.
  systemd.services = {
    "podman-pinned-image-check" = lib.mkIf (pinned != { }) {
      description = "Check for updates to digest-pinned container images";
      serviceConfig = {
        Type = "oneshot";
      };
      script = lib.getExe check;
    };
  }
  // lib.mapAttrs' (
    # A container that needs to pull its image at boot can fail transiently while
    # DNS/DHCP is still coming up. With systemd's default limits that exhausts
    # the five restarts in seconds and leaves the unit start-limit-hit forever.
    # Keep retrying slowly until the network/registry is reachable.
    _name: container:
    lib.nameValuePair container.serviceName {
      unitConfig.StartLimitIntervalSec = 0;
      serviceConfig.RestartSec = "15s";
    }
  ) config.virtualisation.oci-containers.containers;

  systemd.timers."podman-pinned-image-check" = lib.mkIf (pinned != { }) {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "daily";
      Persistent = true;
    };
  };
}
