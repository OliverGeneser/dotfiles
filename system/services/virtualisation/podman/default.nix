{ config, ... }:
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
}
