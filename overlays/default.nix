{
  inputs,
  withSystemVencord,
  ...
}:
{
  imports = [ inputs.flake-parts.flakeModules.easyOverlay ];

  flake.overlays = rec {
    upstreams = inputs.nixpkgs.lib.composeManyExtensions [
      beekeeper-studio
      inputs.blood-nix.overlays.default
      bun
      gitbutler
      linuxPackages_latest
      #lutris
      #reuse
      super-slicer
      turbo-unwrapped
      turso-cli
      #viddy
      #voxtype
    ];

    beekeeper-studio = self: super: {
      beekeeper-studio = super.beekeeper-studio.overrideAttrs (
        final: prev: {
          version = "6.3.7";

          src = super.fetchurl {
            url = "https://github.com/beekeeper-studio/beekeeper-studio/releases/download/v${final.version}/beekeeper-studio_${final.version}_amd64.deb";
            hash = "sha256-3siUUGAGmCsey47I6+JJ2HYBI+tcmveJsMFL1wlWGj8=";
          };

          # 6.1.6 bundles musl duckdb bindings that auto-patchelf can't satisfy.
          # They are unused on glibc systems, so ignore the missing musl libc.
          autoPatchelfIgnoreMissingDeps = (prev.autoPatchelfIgnoreMissingDeps or [ ]) ++ [
            "libc.musl-x86_64.so.1"
          ];
        }
      );
    };

    bun = self: super: {
      bun = super.bun.overrideAttrs (
        final: prev: {
          version = "1.5.0";

          src = super.fetchurl {
            url = "https://github.com/oven-sh/bun/releases/download/bun-v${final.version}/bun-linux-x64.zip";
            hash = "sha256-qIJw1DASw90L9B8Zd691OFHDg7F5yImuHbqCLENTO44=";
          };
        }
      );
    };

    efitools = self: super: {
      efitools = super.efitools.overrideAttrs (old: {
        patches = (old.patches or [ ]) ++ [
          ./patch-efitools.patch
        ];
      });
    };

    gitbutler = self: super: {
      # gitbutler 0.22.3 apps/web requires Node 24.x, while nixpkgs defaults
      # to nodejs 26. Pin both nodejs and pnpm's embedded nodejs-slim to 24.
      gitbutler =
        (super.gitbutler.override {
          nodejs = super.nodejs_24;
          pnpm_10 = super.pnpm_10.override {
            nodejs-slim = super.nodejs-slim_24;
          };
        }).overrideAttrs
          (old: {
            # git-url-parse 0.6.0 uses `dyn Parser` just to name an associated
            # type; newer rustc rejects that as not dyn-compatible. Spell out the
            # concrete Output types instead.
            postPatch = (old.postPatch or "") + ''
              patch -d "$cargoDepsCopy/source-registry-0/git-url-parse-0.6.0" -p1 \
                < ${./gitbutler-fix-git-url-parse.patch}
            '';

            # TUI snapshot tests assert relative commit ages ("26y ago"), which
            # drift with the current date; skip the test suite.
            doCheck = false;
          });
    };

    linuxPackages_latest = self: super: {
      linuxPackages_latest = super.linuxPackages_latest.extend (
        _: lpprev: {
          ddcci-driver = lpprev.ddcci-driver.overrideAttrs (old: {
            patches = (old.patches or [ ]) ++ [
              # allows detection even if monitor does not report itself as such
              ./ddcci-fix-missing-tags.patch
              # retry core device detection so brightness works from boot
              # instead of only after a manual module reload (DDC/CI isn't
              # responsive yet when the udev rule instantiates the device)
              ./ddcci-probe-retry.patch
            ];
          });

          # xone 0.5.8 fails to build on kernel 7.4 because
          # snd_card_free_on_error() was removed. 0.6.2 fixes this.
          xone = lpprev.xone.overrideAttrs (
            final: _: {
              version = "0.6.2";

              src = super.fetchFromGitHub {
                owner = "dlundqvist";
                repo = "xone";
                tag = "v${final.version}";
                hash = "sha256-rBGXDXx3PkuN+qSsl/oWJrqsdaUtoxowxe4OB6w3hFw=";
              };
            }
          );
        }
      );
    };

    lutris = self: super: {
      # Backport of nixpkgs 7f22afb ("lutris: drop gtk2", 2026-11-02), not yet
      # in nixos-unstable. gtk2 is marked broken pending removal
      # (https://github.com/NixOS/nixpkgs/issues/410814) and lutris' FHS env
      # was the only thing pulling it in. Filter by pname so the broken gtk2
      # derivation is never forced. Drop once nixos-unstable has the commit.
      lutris = super.lutris.override {
        buildFHSEnv =
          args:
          super.buildFHSEnv (
            args
            // {
              multiPkgs = pkgs: builtins.filter (p: (p.pname or "") != "gtk+") (args.multiPkgs pkgs);
            }
          );
      };
    };

    nvidia = self: super: {
      linuxPackages_latest = super.linuxPackages_latest.extend (
        lpFinal: lpPrev: {
          nvidiaPackages = lpPrev.nvidiaPackages // {
            beta = lpPrev.nvidiaPackages.beta // {
              open = lpPrev.nvidiaPackages.beta.open.overrideAttrs (old: {
                patches = (old.patches or [ ]) ++ [
                  ./patch-nvidia.patch
                ];
              });
            };
          };
        }
      );
    };

    openldap = self: super: {
      openldap = super.openldap.overrideAttrs (_: {
        doCheck = false;
      });
    };

    super-slicer = self: super: {
      # 2.7.61.6 passes Eigen's lazy cast expression to distance_to_squared(),
      # which expects a concrete Vec; materialize it first.
      super-slicer-beta = super.super-slicer-beta.overrideAttrs (old: {
        patches = (old.patches or [ ]) ++ [
          ./super-slicer-fix-eigen-cast.patch
        ];
      });
    };

    reuse = self: super: {
      # Workaround for upstream nixpkgs bug (2026-10):
      # python reuse-6.2.0 fails with "failed to produce output path for
      # output 'man'". sphinx-hook.sh does `eval "__sphinxBuilders=($sphinxBuilders)"`
      # which only expands to the first element when sphinxBuilders is a bash
      # array (structuredAttrs), so the "man" builder never runs and $man is
      # never created. Using a string makes the eval split correctly into
      # both builders and matches the cached Hydra build.
      pythonPackagesExtensions = (super.pythonPackagesExtensions or [ ]) ++ [
        (py-self: py-super: {
          reuse = py-super.reuse.overrideAttrs (_: {
            sphinxBuilders = "html man";
          });
        })
      ];
    };

    turso-cli = self: super: {
      turso-cli = super.turso-cli.overrideAttrs (
        final: prev: {
          version = "1.0.34";

          vendorHash = "sha256-wutbVEWWoTdgwtG6IXgCYEGn/rdmaPbLGcFeCTS2VNE=";

          src = prev.src.override {
            tag = "v${final.version}";
            hash = "sha256-cMEFInZqQOIWrfZVE7D/csdelMk7OkVSZl8MPhW7Y9I=";
          };
        }
      );
    };

    turbo-unwrapped = self: super: {
      # rustc 1.100 removed box_patterns; patch turborepo-cache/turborepo-lsp
      # to avoid the feature. Also keep the system libs workaround for the
      # nixpkgs cargoSetupHook.
      turbo-unwrapped = super.turbo-unwrapped.overrideAttrs (old: {
        nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [
          super.pkg-config
        ];
        buildInputs = (old.buildInputs or [ ]) ++ [
          super.zstd
          super.openssl
          super.aws-lc
        ];
        patches = (old.patches or [ ]) ++ [
          ./turbo-fix-box-patterns.patch
        ];
      });
    };

    viddy = self: super: {
      # Workaround for nixpkgs cargoSetupHook forcing system sqlite
      # (LIBSQLITE3_SYS_USE_PKG_CONFIG=1) while viddy 1.3.1 declares no
      # buildInputs. Upstream needs pkg-config + sqlite; add them here until
      # nixpkgs fixes pkgs/by-name/vi/viddy/package.nix.
      viddy = super.viddy.overrideAttrs (old: {
        nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [
          super.pkg-config
        ];
        buildInputs = (old.buildInputs or [ ]) ++ [
          super.sqlite
        ];
      });
    };

    voxtype = self: super: {
      # Same class of fix as viddy: voxtype 1.1.1 links -lsqlite3 (via
      # rusqlite) but doesn't declare sqlite in buildInputs. The new
      # cargoSetupHook forces LIBSQLITE3_SYS_USE_PKG_CONFIG=1, so the link
      # fails without system sqlite.
      voxtype = super.voxtype.overrideAttrs (old: {
        buildInputs = (old.buildInputs or [ ]) ++ [
          super.sqlite
        ];
      });
    };
  };
}
