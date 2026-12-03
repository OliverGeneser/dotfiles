{
  config,
  lib,
  pkgs,
  options,
  ...
}:
let
  inherit (lib) mkIf mkOption types;
  cfg = config.terminal.programs.ssh;

  allowedPqKexAlgorithms = [
    "mlkem768x25519-sha256"
    "sntrup761x25519-sha512"
    "sntrup761x25519-sha512@openssh.com"
  ];
in
{
  options.terminal.programs.ssh = {
    withGSSAPI = mkOption {
      type = types.bool;
      default = false;
      description = "Enable GSSAPIAuthentication";
    };

    extraHosts = mkOption {
      type = options.programs.ssh.settings.type;
      default = { };
      description = "A set of extra SSH hosts.";
    };
  };

  config = {
    services.ssh-agent.enable = true;

    assertions = [
      {
        assertion = lib.all (
          host:
          let
            kex = host.data.KexAlgorithms or null;
          in
          kex == null || lib.all (a: builtins.elem a allowedPqKexAlgorithms) (lib.toList kex)
        ) (builtins.attrValues config.programs.ssh.settings);
        message = "SSH client must force post-quantum KEX only (mlkem768x25519-sha256, sntrup761x25519-sha512). Remove classical KexAlgorithms from programs.ssh.settings.";
      }
    ];

    programs.ssh = {
      enable = true;
      enableDefaultConfig = false;
      settings = {
        "*" = {
          ForwardAgent = true;
          AddKeysToAgent = "yes";
          KexAlgorithms = [
            "mlkem768x25519-sha256"
          ];
        };
        "gitlab.cern.ch" = {
          User = "ogeneser";
          KexAlgorithms = [
            "mlkem768x25519-sha256"
            "sntrup761x25519-sha512"
            "sntrup761x25519-sha512@openssh.com"
          ];
          ForwardAgent = true;
        };

      }
      // cfg.extraHosts;
      package = if cfg.withGSSAPI then pkgs.openssh_gssapi else pkgs.openssh;
    };
  };
}
