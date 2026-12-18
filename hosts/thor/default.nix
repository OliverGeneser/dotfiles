{
  pkgs,
  self,
  inputs,
  lib,
  config,
  ...
}:
let
  # The runner calls signal-cli itself (as root); use the wrapper so it runs
  # as the account owner (system/services/signal-notify.nix).
  snapraid-btrfs-runner =
    self.packages.${pkgs.stdenv.hostPlatform.system}.snapraid-btrfs-runner.override
      {
        signal-cli = config.custom.signal.cli;
      };
in
{
  imports = [
    ./hardware-configuration.nix
    ./disks.nix
  ];

  config = {
    custom = {
      user.name = "nixos";

      # Stationary home server: keep announcing mDNS services.
      network.avahi.publish = true;

      services = {
        postgresql = {
          backupLocation = "/mnt/storage/vault/postgresql";
        };

        syncthing = {
          devices = {
            "oliver" = {
              id = "EVZY72B-QB2I3KS-IQIXSPN-EV7Y3BX-TXJFDXZ-HISKJIB-MS6XVKT-QDDZQQS";
            };
            "enterprise" = {
              id = "4NW7R3L-2MNRG2Q-AZFFT2P-33FI6L3-T3FYW3P-S3GE3MR-PLI3OKP-CJTAFQ5";
            };
            "apollo" = {
              id = "YX2IAXK-3MDJKKG-O6NXVKH-V2RBIZX-5M4I73R-R65A6B6-QHX7OUU-ETH7EQB";
            };
            "ariane" = {
              id = "J23DJJ5-XXGSCKX-SRHBGRL-YOAGKNI-324SCVQ-MKRRANP-QDOYVWS-L3XWAQR";
            };
          };

          folders = {
            # Name of folder in Syncthing, also the folder ID
            "Oliver Photos" = {
              id = "hd1901_jc5r-photos";
              path = "/mnt/storage/vault/homes/Oliver/Syncthing/Photos"; # Which folder to add to Syncthing
              devices = [ "oliver" ]; # Which devices to share the folder with
            };

            "dev" = {
              id = "rrk9d-szxeq";
              path = "/mnt/storage/vault/backup/dev"; # Which folder to add to Syncthing
              devices = [ "enterprise" ]; # Which devices to share the folder with
              type = "receiveonly";
            };
          };
        };
      };
    };

    boot = {
      kernelPackages = lib.mkForce pkgs.linuxPackages_6_18;
      kernelModules = [
        "zfs"
        "coretemp"
        # Provided in-tree by kernel 6.18 (CONFIG_SENSORS_IT87=m); the
        # out-of-tree fork was dropped. force_id is still needed below
        # because this board's chip (0x8620) isn't auto-detected.
        "it87"
      ];
      supportedFilesystems = lib.mkForce [
        "btrfs"
        "zfs"
      ];
      resumeDevice = "/dev/disk/by-label/nixos";
      # sudo btrfs inspect-internal map-swapfile -r /swap/swapfile
      kernelParams = [
        "resume_offset=533760"
      ];

      extraModprobeConfig = ''
        options it87 force_id=0x8620
      '';

      zfs = {
        forceImportAll = false;
        forceImportRoot = false;
      };
    };

    environment = {
      # nh default flake
      variables.NH_OS_FLAKE = "/home/nixos/dotfiles";

      systemPackages = with pkgs; [
        nfs-utils
        xfsprogs
        e2fsprogs
        dnsutils
        smartmontools
        lm_sensors
        git
        pciutils
        mergerfs
        mergerfs-tools
        self.packages.${pkgs.stdenv.hostPlatform.system}.snapraid-btrfs
        snapraid-btrfs-runner
        # signal-cli comes from system/services/signal-notify.nix (wrapper)
      ];
    };

    networking = {
      hostName = "thor";
      nftables.enable = true;
      # No host-wide ports here. Web services are only reachable from the
      # tailnet via Traefik (tailscale0 is trusted). Opened by their modules:
      # SSH, Syncthing sync (network/syncthing.nix), and temporarily Immich
      # (services/immich.nix) and Jellyfin (services/jellyfin.nix) for LAN.
    };

    security.tpm2.enable = true;

    hardware.sensor.hddtemp = {
      enable = true;
      drives = [
        "/dev/disk/by-id/ata-ST20000NM007D-3DJ103_WVT0XWWL"
        "/dev/disk/by-id/ata-HUH721212ALE601_8HJ6EGGH"
        "/dev/disk/by-id/ata-WDC_WUH721414ALE6L4_Y6GJ5Z5C"
      ];
    };

    services = {
      # for SSD/NVME
      fstrim.enable = true;

      zfs = {
        trim = {
          enable = true;
          interval = "weekly";
        };

        autoScrub = {
          enable = true;
          pools = [ "tank" ];
          interval = "weekly";
        };

        zed = {
          settings = {
            # Root-only directory; /tmp is world-writable (symlink tricks).
            ZED_DEBUG_LOG = "/var/log/zed.debug.log";

            ZED_NOTIFY_INTERVAL_SECS = 3600;
            ZED_NOTIFY_VERBOSE = true;

            ZED_USE_ENCLOSURE_LEDS = true;
            ZED_SCRUB_AFTER_RESILVER = true;

            # Notify via Signal. ZED has no generic notifier hook (there is no
            # ZED_NOTIFY_PROG), so use the email path: ZED pipes the message
            # body to ZED_EMAIL_PROG and passes the subject as the argument.
            # ZED_EMAIL_ADDR only has to be non-empty.
            ZED_EMAIL_ADDR = [ "signal" ];
            ZED_EMAIL_PROG = lib.getExe config.custom.signal.notify;
            ZED_EMAIL_OPTS = "'@SUBJECT@'";
          };
        };
      };

      hddfancontrol = {
        enable = true;
        settings = {
          harddrives = {
            disks = [
              "/dev/disk/by-id/ata-ST20000NM007D-3DJ103_WVT0XWWL"
              "/dev/disk/by-id/ata-HUH721212ALE601_8HJ6EGGH"
              "/dev/disk/by-id/ata-WDC_WUH721414ALE6L4_Y6GJ5Z5C"
            ];
            # https://forums.servethehome.com/index.php?threads/12gen-n-series-nas-motherboard-topton-cwwk.42432/page-48#post-457741
            pwmPaths = [ "/sys/class/hwmon/hwmon4/device/pwm3" ];
            extraArgs = [
              "-i 30sec"
            ];
          };
        };
      };

      snapraid = {
        enable = true;
        dataDisks = {
          d1 = "/mnt/disk1";
          d2 = "/mnt/disk2";
        };
        contentFiles = [
          "/persist/var/snapraid.content"
          "/mnt/snapraid-content/disk1/snapraid.content"
          "/mnt/snapraid-content/disk2/snapraid.content"
        ];
        parityFiles = [
          "/mnt/parity1/snapraid.parity"
        ];
        exclude = [
          "*.unrecoverable"
          "/tmp/"
          "/lost+found/"
          "downloads/"
          "appdata/"
          "*.!sync"
          "/.snapshots/"
          ".Trash-1000/"
        ];
        sync.interval = "";
        scrub = {
          interval = "";
        };
      };

      snapper = {
        configs = {
          d1 = {
            SUBVOLUME = "/mnt/disk1";
            ALLOW_GROUPS = [ "wheel" ];
            SYNC_ACL = true;
          };
          d2 = {
            SUBVOLUME = "/mnt/disk2";
            ALLOW_GROUPS = [ "wheel" ];
            SYNC_ACL = true;
          };
        };
      };
    };

    systemd = {
      services = {
        # server.nix disables wait-online globally, but thor's containers may
        # need to pull images at boot. Without this they race DNS/DHCP and
        # fail before ghcr.io/other registries become resolvable.
        NetworkManager-wait-online.enable = lib.mkForce true;

        snapraid-btrfs-sync = {
          description = "Run the snapraid-btrfs sync with the runner";
          startAt = "01:00";
          serviceConfig = {
            Type = "oneshot";
            User = "root";
            ExecStart = lib.getExe' snapraid-btrfs-runner "snapraid-btrfs-runner";
          };
        };
        mattermost-youtube-reminder = {
          description = "Mattermost YouTube Vote Reminder";

          environment.TZ = "Europe/Zurich";

          serviceConfig = {
            Type = "oneshot";
            User = "nixos";
            WorkingDirectory = "/home/nixos/mattermost-dj-bot";
          };

          path = with pkgs; [
            python3
            coreutils
          ];

          script = ''
            ./mattermost_youtube_vote.py remind \
              --env-file .env \
              --end-time 17:30 \
              >> cron.log 2>&1
          '';
        };
        mattermost-youtube-winner = {
          description = "Mattermost YouTube Vote Winner";

          serviceConfig = {
            Type = "oneshot";
            User = "nixos";
            WorkingDirectory = "/home/nixos/mattermost-dj-bot";
          };
          path = with pkgs; [
            python3
            coreutils
          ];

          script = ''
            ./mattermost_youtube_vote.py winner \
             --env-file .env \
                >> cron.log 2>&1
          '';
        };
        mattermost-youtube-submission-check = {
          description = "Mattermost YouTube Submission Check";

          serviceConfig = {
            Type = "oneshot";
            User = "nixos";
            WorkingDirectory = "/home/nixos/mattermost-dj-bot";
          };

          path = with pkgs; [
            python3
            coreutils
          ];

          script = ''
            ./mattermost_youtube_vote.py check-submissions \
              --env-file .env \
              >> cron.log 2>&1
          '';
        };
      };

      timers = {
        mattermost-youtube-reminder = {
          wantedBy = [ "timers.target" ];

          timerConfig = {
            # Mon-Fri at 14:00, 16:00
            OnCalendar = [
              "Mon..Fri 14:00 Europe/Zurich"
              "Mon..Fri 16:00 Europe/Zurich"
            ];
            Persistent = true;
          };
        };
        mattermost-youtube-winner = {
          wantedBy = [ "timers.target" ];

          timerConfig = {
            # Mon-Fri at 17:30
            OnCalendar = "Mon..Fri 17:30 Europe/Zurich";
            Persistent = true;
          };
        };
        mattermost-youtube-submission-check = {
          wantedBy = [ "timers.target" ];

          timerConfig = {
            # Mon-Fri at 10:30 Geneva time
            OnCalendar = "Mon..Fri 10:30 Europe/Zurich";
            Persistent = false;
          };
        };
      };
    };

    system.core.impermanence = {
      encryption = false;
      files = [
        "/var/snapraid.content"
      ];
      directories = [
        "/srv/"
        "/data/docker-volumes"
        "/data/torrents"
        "/var/qbittorrent"
        "/var/lib/jellyfin"
        "/var/lib/immich"
        "/var/lib/redis-immich"
        "/var/lib/traefik"
        "/var/lib/postgresql"
        "/etc/zfs"
      ];
    };
  };
}
