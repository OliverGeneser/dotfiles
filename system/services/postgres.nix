{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib) mkOption types;
  cfg = config.custom.services.postgresql;
in
{
  options.custom.services.postgresql = {
    databases = mkOption {
      type = types.listOf types.str;
      default = [ ];
      example = [ "local" ];
      description = "The databases to ensure is instatiated.";
    };
    backupLocation = mkOption {
      type = types.str;
      default = "/var/backup/postgresql";
      example = "/var/backup/postgresql";
      description = "The backup location for postgres.";
    };
  };

  config = {
    services = {
      postgresql = {
        enable = true;
        package = pkgs.postgresql_16_jit;
        ensureDatabases = [ "local" ] ++ cfg.databases;
        extensions = ps: with ps; [ vectorchord ];
        # Unix socket only (no TCP). Peer auth: the connecting OS user may only
        # use the roles that the "local" map below allows.
        authentication = lib.mkOverride 10 ''
          #type database user auth-method options
          local  all      all  peer        map=local
        '';
        identMap = ''
          # map  system-user  database-role
          # every OS user may connect as the role with the same name (immich -> immich, postgres -> postgres)
          local  /^(.*)$      \1
          local  root         postgres
          # the main user may connect as any role, for local development
          local  ${config.custom.user.name}  /^.*$
        '';
        settings = {
          shared_preload_libraries = [ "vchord.so" ];
          search_path = "\"$user\", public, vectors";
        };
      };

      postgresqlBackup = {
        enable = true;
        location = cfg.backupLocation;
        backupAll = true;
        startAt = "*-*-* 10:00:00";
      };
    };
  };
}
