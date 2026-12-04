{ pkgs, ... }:
{
  home.packages = with pkgs; [
    arion
    podman
    podman-compose
    podman-tui
  ];

  # Docker API tools (act, testcontainers, docker-compose, ...) talk to the
  # rootless Podman socket; the NixOS podman module enables podman.socket in
  # the user manager.
  home.sessionVariables.DOCKER_HOST = "unix://$XDG_RUNTIME_DIR/podman/podman.sock";
}
