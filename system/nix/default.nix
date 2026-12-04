{
  config,
  pkgs,
  inputs,
  lib,
  ...
}:
{
  imports = [
    ./nh.nix
    ./nix-ld.nix
    ./nixpkgs.nix
    ./substituters.nix
  ];

  sops.secrets = {
    cloudflare_api_token = {
      sopsFile = ../secrets.yaml;
      owner = config.custom.user.name;
    };
    cloudflare_default_account_id = {
      sopsFile = ../secrets.yaml;
      owner = config.custom.user.name;
    };
    context7_api_key = {
      sopsFile = ../secrets.yaml;
      owner = config.custom.user.name;
    };
    litellm_api_url = {
      sopsFile = ../secrets.yaml;
      owner = config.custom.user.name;
    };
    litellm_api_key = {
      sopsFile = ../secrets.yaml;
      owner = config.custom.user.name;
    };
    nix_access_tokens = {
      sopsFile = ../secrets.yaml;
      owner = config.custom.user.name;
    };
    searxng_api_url = {
      sopsFile = ../secrets.yaml;
      owner = config.custom.user.name;
    };
  };

  # API secrets are not exported into every shell. Tools that need them read
  # the files directly (opencode {file:...}) or through a wrapper (claude, codex);
  # for anything else, opt in per command: `with-secrets wrangler deploy`.
  environment.systemPackages =
    let
      secretEnv = {
        CLOUDFLARE_API_TOKEN = "cloudflare_api_token";
        CLOUDFLARE_DEFAULT_ACCOUNT_ID = "cloudflare_default_account_id";
        CONTEXT7_API_KEY = "context7_api_key";
        SEARXNG_API_URL = "searxng_api_url";
        LITELLM_API_URL = "litellm_api_url";
        LITELLM_API_KEY = "litellm_api_key";
      };
    in
    [
      pkgs.git
      (pkgs.writeShellApplication {
        name = "with-secrets";
        text = ''
          if [ "$#" -eq 0 ]; then
            echo "usage: with-secrets <command> [args...]" >&2
            echo "runs <command> with: ${lib.concatStringsSep " " (lib.attrNames secretEnv)}" >&2
            exit 64
          fi
        ''
        + lib.concatStrings (
          lib.mapAttrsToList (var: secret: ''
            ${var}="$(< ${config.sops.secrets.${secret}.path})"
            export ${var}
          '') secretEnv
        )
        + ''
          exec "$@"
        '';
      })
    ];

  nix =
    let
      flakeInputs = lib.filterAttrs (_: v: lib.isType "flake" v) inputs;
    in
    {
      # lix 2.95 (pkgs.lix / stable) is broken on current nixpkgs:
      # common-lix.nix passes -Dmimalloc=disabled but 2.95's meson.build
      # has no such option, so configure fails with
      # `ERROR: Unknown option: "mimalloc"`. Use 2.96 which supports it
      # and is already in the binary cache.
      package = pkgs.lixPackageSets.lix_2_96.lix;

      # pin the registry to avoid downloading and evaling a new nixpkgs version every time
      registry = lib.mapAttrs (_: v: { flake = v; }) flakeInputs;

      # Weekly `nix-store --optimise` via systemd timer instead of
      # auto-optimise-store, which hardlinks during every build.
      optimise.automatic = true;

      settings = {
        builders-use-substitutes = true;
        experimental-features = [
          "nix-command"
          "flakes"
        ];
        flake-registry = "/etc/nix/registry.json";

        # for direnv GC roots
        keep-derivations = true;
        keep-outputs = true;

        # trusted-users is left at the NixOS default (root only): trusted users
        # can import unsigned store paths and set substituters, which is
        # equivalent to root. Builds still work for everyone.

        system-features = [
          "kvm"
          "big-parallel"
          "nixos-test"
        ];

        accept-flake-config = false;

        # set the path for channels compat
        nix-path = lib.mapAttrsToList (key: _: "${key}=flake:${key}") config.nix.registry;
      };

      extraOptions = ''
        !include ${config.sops.secrets.nix_access_tokens.path}
      '';
    };
}
