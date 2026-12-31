{
  self,
  config,
  pkgs,
  lib,
  ...
}:
{
  # Runtime
  # Container images are pinned by digest (refresh with
  # skopeo inspect --format '{{.Digest}}' docker://<image>:latest).
  # The podman-pinned-image-check timer (see ../podman) diffs each pin
  # against the registry daily and alerts via Signal when stale.
  virtualisation.podman = {
    enable = true;
    autoPrune.enable = true;
    dockerCompat = true;
    defaultNetwork.settings = {
      # Required for container networking to be able to use names.
      dns_enabled = true;
    };
  };

  sops.secrets = {
    gluetun_env = {
      sopsFile = ../../secrets.yaml;
    };
    qbittorrent_env = {
      sopsFile = ../../secrets.yaml;
    };
    seerr_env = {
      sopsFile = ../../secrets.yaml;
    };
    radarr_env = {
      sopsFile = ../../secrets.yaml;
    };
    sonarr_env = {
      sopsFile = ../../secrets.yaml;
    };
    prowlarr_env = {
      sopsFile = ../../secrets.yaml;
    };
  };

  # Enable container name DNS for non-default Podman networks.
  # https://github.com/NixOS/nixpkgs/issues/226365
  networking.firewall.interfaces."podman*" = {
    allowedTCPPorts = [
      6881
      7878
      8888
      8388
      8090
      8095
      8989
      9696
    ];
    allowedUDPPorts = [
      53
      5353
      6881
      8388
      8989
      9696
    ];
  };

  virtualisation.oci-containers.backend = "podman";

  # Containers
  virtualisation.oci-containers.containers."gluetun" = {
    image = "ghcr.io/qdm12/gluetun:latest@sha256:c7efbbfde069f96cb52a9ff423e9fd39e8816e71db1c65f9cc90492218198c01";
    environmentFiles = [ config.sops.secrets.gluetun_env.path ];
    volumes = [
      "/persist/docker-volumes/gluetun:/gluetun:rw"
    ];
    # Published on localhost only: Podman's port forwarding bypasses the NixOS
    # firewall, so 0.0.0.0 would expose these (incl. the HTTP/shadowsocks
    # proxies) to the whole LAN. Traefik reaches them on 127.0.0.1.
    ports = [
      "127.0.0.1:6881:6881"
      "127.0.0.1:7878:7878/tcp"
      "127.0.0.1:8090:8090/tcp"
      "127.0.0.1:8095:8095/tcp"
      "127.0.0.1:8388:8388"
      "127.0.0.1:8888:8888/tcp"
      "127.0.0.1:8989:8989"
      "127.0.0.1:9696:9696"
    ];
    log-driver = "journald";
    extraOptions = [
      "--cap-add=NET_ADMIN"
      "--device=/dev/net/tun:/dev/net/tun:rwm"
      "--network-alias=gluetun"
      "--network=gluetun_default"
      "--security-opt=no-new-privileges:true"
    ];
  };

  systemd.services."podman-gluetun" = {
    serviceConfig = {
      Restart = lib.mkOverride 90 "always";
    };
    after = [
      "podman-network-gluetun_default.service"
    ];
    requires = [
      "podman-network-gluetun_default.service"
    ];
    partOf = [
      "podman-compose-gluetun-root.target"
    ];
    wantedBy = [
      "podman-compose-gluetun-root.target"
    ];
  };

  virtualisation.oci-containers.containers."qbittorrent" = {
    image = "lscr.io/linuxserver/qbittorrent:latest@sha256:868760f6cfd3c2c5ecb759ddf95767f054cd2d04a4bae5bc5968274b171c6754";
    environmentFiles = [ config.sops.secrets.qbittorrent_env.path ];
    volumes = [
      "/persist/torrents:/data/torrents:rw"
      "/mnt/storage/media:/data/media:rw"
      "/persist/docker-volumes/qbittorrent:/config:rw"
    ];
    dependsOn = [
      "gluetun"
    ];
    log-driver = "journald";
    extraOptions = [
      "--network=container:gluetun"
      "--security-opt=no-new-privileges:true"
    ];
  };

  systemd.services."podman-qbittorrent" = {
    serviceConfig = {
      Restart = lib.mkOverride 90 "always";
    };
    partOf = [
      "podman-compose-gluetun-root.target"
    ];
    wantedBy = [
      "podman-compose-gluetun-root.target"
    ];
  };

  virtualisation.oci-containers.containers."seerr" = {
    image = "ghcr.io/seerr-team/seerr:latest@sha256:aadee014b40e28cf9aa4928bc9d1183a6eb08f8c44d543cddc9efdcb16549be2";
    environmentFiles = [ config.sops.secrets.seerr_env.path ];
    volumes = [
      "/persist/docker-volumes/seerr:/app/config:rw"
    ];
    dependsOn = [
      "gluetun"
    ];
    log-driver = "journald";
    extraOptions = [
      "--init"
      "--network=container:gluetun"
      "--security-opt=no-new-privileges:true"
    ];
  };

  systemd.services."podman-seerr" = {
    serviceConfig = {
      Restart = lib.mkOverride 90 "always";
    };
    partOf = [
      "podman-compose-gluetun-root.target"
    ];
    wantedBy = [
      "podman-compose-gluetun-root.target"
    ];
  };

  virtualisation.oci-containers.containers."radarr" = {
    image = "ghcr.io/hotio/radarr:latest@sha256:20e980c1a815c55c3ea252c602f2927b78e98aee8420814a044c9e2d42ef6f2b";
    environmentFiles = [ config.sops.secrets.radarr_env.path ];
    volumes = [
      "/persist/etc/localtime:/etc/localtime:ro"
      "/persist/docker-volumes/radarr:/config:rw"
      "/persist/torrents:/data/torrents:rw"
      "/mnt/storage/media:/data/media:rw"
    ];
    dependsOn = [
      "gluetun"
    ];
    log-driver = "journald";
    extraOptions = [
      "--network=container:gluetun"
      "--security-opt=no-new-privileges:true"
    ];
  };

  systemd.services."podman-radarr" = {
    serviceConfig = {
      Restart = lib.mkOverride 90 "always";
    };
    partOf = [
      "podman-compose-gluetun-root.target"
    ];
    wantedBy = [
      "podman-compose-gluetun-root.target"
    ];
  };

  virtualisation.oci-containers.containers."sonarr" = {
    image = "ghcr.io/hotio/sonarr:latest@sha256:97eaaa770ee37734002c4071bd0b317b24cc97b3189f9b14a683ff602737b307";
    environmentFiles = [ config.sops.secrets.sonarr_env.path ];
    volumes = [
      "/persist/etc/localtime:/etc/localtime:ro"
      "/persist/docker-volumes/sonarr:/config:rw"
      "/persist/torrents:/data/torrents:rw"
      "/mnt/storage/media:/data/media:rw"
    ];
    dependsOn = [
      "gluetun"
    ];
    log-driver = "journald";
    extraOptions = [
      "--network=container:gluetun"
      "--security-opt=no-new-privileges:true"
    ];
  };

  systemd.services."podman-sonarr" = {
    serviceConfig = {
      Restart = lib.mkOverride 90 "always";
    };
    partOf = [
      "podman-compose-gluetun-root.target"
    ];
    wantedBy = [
      "podman-compose-gluetun-root.target"
    ];
  };

  virtualisation.oci-containers.containers."prowlarr" = {
    image = "ghcr.io/hotio/prowlarr:latest@sha256:765ab0a24e7d8751758f31b53ee1930017a744b31fca4fc28ef1888ae569df3f";
    environmentFiles = [ config.sops.secrets.prowlarr_env.path ];
    volumes = [
      "/persist/etc/localtime:/etc/localtime:ro"
      "/persist/docker-volumes/prowlarr:/config:rw"
    ];
    dependsOn = [
      "gluetun"
    ];
    log-driver = "journald";
    extraOptions = [
      "--network=container:gluetun"
      "--security-opt=no-new-privileges:true"
    ];
  };

  systemd.services."podman-prowlarr" = {
    serviceConfig = {
      Restart = lib.mkOverride 90 "always";
    };
    partOf = [
      "podman-compose-gluetun-root.target"
    ];
    wantedBy = [
      "podman-compose-gluetun-root.target"
    ];
  };

  # Networks
  systemd.services."podman-network-gluetun_default" = {
    path = [ pkgs.podman ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStop = "podman network rm -f gluetun_default";
    };
    script = ''
      podman network inspect gluetun_default || podman network create gluetun_default
    '';
    partOf = [ "podman-compose-gluetun-root.target" ];
    wantedBy = [ "podman-compose-gluetun-root.target" ];
  };

  # Root service
  # When started, this will automatically create all resources and start
  # the containers. When stopped, this will teardown all resources.
  systemd.targets."podman-compose-gluetun-root" = {
    unitConfig = {
      Description = "Root target generated by compose2nix.";
    };
    wantedBy = [ "multi-user.target" ];
  };
}
