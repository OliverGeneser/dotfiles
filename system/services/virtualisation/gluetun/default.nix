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

  networking.firewall.interfaces."gluetun_default" = {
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
    image = "ghcr.io/qdm12/gluetun:latest@sha256:386bb044064ca50afed6eba43fff0d10e15c9c62752b415c6a6b219e4065c870";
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
    image = "lscr.io/linuxserver/qbittorrent:latest@sha256:bed7ec2b4268d7a904c864440a78c18ecc53e6b7e054413e9d1c99afb8c7f163";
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
    image = "ghcr.io/hotio/radarr:latest@sha256:a7aae64feb5e19d73b0e861e48b09c3ac9fac8fb17bd76a58fae4e0367b00865";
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
    image = "ghcr.io/hotio/sonarr:latest@sha256:b983e6ef28c03e31024ac81517163dc1b13652ee6e0c454a2e12dd2940aa6f13";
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
    image = "ghcr.io/hotio/prowlarr:latest@sha256:862d1bd93b7a8bc1ceaa63dccc01c4eaa27c7e32a3824f94be2c240d4ef523ae";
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
