{ inputs, ... }: {
  imports = [
    inputs.git-hooks.flakeModule
    inputs.treefmt-nix.flakeModule
  ];

  perSystem = {
    pre-commit.settings = {
      excludes = [
        "flake.lock"
        "secrets\\.ya?ml$"
      ];
      hooks.treefmt.enable = true;
    };

    # `nix fmt` runs treefmt directly and ignores pre-commit excludes,
    # so secrets must also be excluded here or prettier rewrites sops files.
    treefmt.settings.excludes = [
      "**/secrets.yaml"
      "**/secrets.yml"
    ];

    treefmt.programs = {
      nixfmt.enable = true;

      prettier = {
        enable = true;
        excludes = [
          ".js"
          ".md"
          ".ts"
        ];
      };
    };
  };
}
