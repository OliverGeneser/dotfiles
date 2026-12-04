{ pkgs, lib, ... }:
let
  # Prebuilt native addons from npm (e.g. canvas) dlopen libuuid. Expose it to
  # node only, instead of a session-wide LD_LIBRARY_PATH that every process
  # inherits.
  nodejs = pkgs.symlinkJoin {
    name = "nodejs-${pkgs.nodejs_24.version}";
    inherit (pkgs.nodejs_24) version meta;
    paths = [ pkgs.nodejs_24 ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram $out/bin/node \
        --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath [ pkgs.libuuid ]}
    '';
  };
in
{
  home.packages = [
    pkgs.corepack_24
    pkgs.zip
  ];

  programs.npm = {
    enable = true;
    # installs the wrapped node (only one node in the profile)
    package = nodejs;
  };
}
