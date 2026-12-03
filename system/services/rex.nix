{
  config,
  inputs,
  ...
}:
{
  imports = [
    inputs.rex.nixosModules.default
  ];

  # Shared Rex server as the `rex` system account on /run/rex/server.sock.
  # Members of the `rex` group can connect. Reach it over SSH with e.g.:
  #   rex -S ssh://nixos@thor ls
  #   rex -S ssh://nixos@thor/run/rex/server.sock ls
  # Personal servers (`rex server start` as a user) keep working alongside it.
  # For Tailscale Serve or per-user login servers, see:
  # https://www.superlogical.com/rex/docs/linux/remote-access
  services.rex.enable = true;

  users.users.${config.custom.user.name}.extraGroups = [ "rex" ];
}
