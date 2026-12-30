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
    image = "ghcr.io/qdm12/gluetun:latest@sha256:c82194893755302d2c4207e8a1a78a465eda14ca905e840b67b52bd248e82c44";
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
    image = "lscr.io/linuxserver/qbittorrent:latest@sha256:5f60c84225b8798b5e5d80773b5f9788858062ae925984be76718bea912f32a7";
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
    image = "ghcr.io/hotio/radarr:latest@sha256:2dbc8a2859c37a1fb00834e63733bc9e54e72a9f60dc4273257b9316d8e9c4d0";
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
    image = "ghcr.io/hotio/sonarr:latest@sha256:33711af48cae83df5ca3013c22dbc84cfd0cc99afa89ee135ae8e664ab1778e4";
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
    image = "ghcr.io/hotio/prowlarr:latest@sha256:6d23297ebdf904c20548cde38f9af15b363604e5f1963221e5266668f7bcceb7";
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
