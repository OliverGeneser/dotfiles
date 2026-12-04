{ config, lib, ... }:
{
  # Syncthing GUI password. Desktops run Syncthing through Home Manager as the
  # main user, so that user owns the secret by default. Hosts running the
  # NixOS service (thor) override the owner in services/syncthing.nix.
  sops.secrets.syncthing_ui_password = {
    sopsFile = ../services/secrets.yaml;
    owner = lib.mkDefault config.custom.user.name;
  };

  # The GUI (8384) is intentionally not opened: it only listens on localhost.
  networking.firewall = {
    allowedUDPPorts = [
      # syncthing QUIC
      22000
      # syncthing discovery broadcast on ipv4 and multicast ipv6
      21027
    ];

    allowedTCPPorts = [
      42355
      # syncthing
      22000
    ];
  };
}
