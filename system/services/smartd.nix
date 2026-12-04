{
  config,
  lib,
  pkgs,
  ...
}:
let
  # Called by smartd (`-M exec`) with the SMARTD_* environment variables set.
  # Sends the warning plus current SMART details to the Signal alert group.
  smartd-signal = pkgs.writeShellApplication {
    name = "smartd-signal";
    runtimeInputs = with pkgs; [
      coreutils
      gnused
      jq
      smartmontools
    ];
    text = ''
      device="''${SMARTD_DEVICE:?SMARTD_DEVICE not set}"
      type="''${SMARTD_DEVICETYPE:-auto}"

      # smartctl exits non-zero (bitmask) exactly when a disk has problems,
      # so never let that abort the alert.
      raw="$(smartctl -i -a -j -d "$type" "$device" || true)"
      health="$({ smartctl -H -d "$type" "$device" || true; } | sed '1,4d')"
      hours="$(jq -r '.power_on_time.hours // "unknown"' <<<"$raw" || echo unknown)"

      case "$device" in
        /dev/sd* | /dev/disk/by-id/ata-*)
          attrs="$(jq -r '.ata_smart_attributes.table[]? | select(.id == 5 or .id == 194 or .id == 196 or .id == 197 or .id == 198) | "\(.name): \(.raw.string)"' <<<"$raw" || true)"
          ;;
        /dev/nvme* | /dev/disk/by-id/nvme-*)
          attrs="$(jq -r '.nvme_smart_health_information_log // {} | {critical_warning, temperature, available_spare, percentage_used, media_errors, num_err_log_entries} | to_entries[] | "\(.key): \(.value)"' <<<"$raw" || true)"
          ;;
        *)
          attrs="no SMART attributes for $device"
          ;;
      esac

      {
        printf '⚠️ SMART warning on %s\n\n' ${lib.escapeShellArg config.networking.hostName}
        printf '%s\n\n' "''${SMARTD_MESSAGE:-}"
        printf 'Device: %s\n' "$device"
        printf 'Drive: %s\n' "''${SMARTD_DEVICEINFO:-unknown}"
        printf 'Failure type: %s\n' "''${SMARTD_FAILTYPE:-unknown}"
        printf 'First seen: %s\n\n' "''${SMARTD_TFIRST:-unknown}"
        printf 'Power on hours: %s\n%s\n\nSMART stats:\n%s\n' "$hours" "$health" "$attrs"
      } | ${lib.getExe config.custom.signal.notify}
    '';
  };

  # Short self-test daily at 02:00, long self-test Saturdays at 03:00.
  options = "-s (S/../.././02|L/../../6/03) -a -o on -S on -m <nomailer> -M exec ${lib.getExe smartd-signal}";
in
{
  # Run by hand to test the alert path, e.g.:
  #   sudo SMARTD_DEVICE=/dev/sda SMARTD_MESSAGE=test smartd-signal
  environment.systemPackages = [ smartd-signal ];

  services.smartd = {
    enable = true;
    autodetect = false;
    devices = map (device: { inherit device options; }) [
      "/dev/sda"
      "/dev/sdb"
      "/dev/sdc"
      "/dev/nvme0"
    ];
  };
}
