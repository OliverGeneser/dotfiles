{
  lib,
  pkgs,
  ...
}:
let
  version = "0.22.7.1";
  sourceMap = {
    x86_64-linux = pkgs.fetchurl {
      url = "https://github.com/imputnet/helium-linux/releases/download/${version}/helium-${version}-x86_64.AppImage";
      hash = "sha256-3j75w3LG5p3eQM7SW8eG/z0/HmMDjElBF4wHDYqscD8=";
    };
    aarch64-linux = pkgs.fetchurl {
      url = "https://github.com/imputnet/helium-linux/releases/download/${version}/helium-${version}-arm64.AppImage";
      hash = "sha256-i0ecrd9bCNgsIwfMXr9DCc0cHSBRuIuBHWw7mDP2hfM=";
    };
  };
in
pkgs.appimageTools.wrapType2 rec {
  pname = "helium";
  inherit version;

  src =
    sourceMap.${pkgs.stdenv.hostPlatform.system}
      or (throw "Unsupported system: ${pkgs.stdenv.hostPlatform.system}");

  passthru.updateScript = pkgs._experimental-update-script-combinators.sequence [
    (pkgs.nix-update-script {
      extraArgs = [
        "--system"
        "x86_64-linux"
        "--flake"
      ];
    })
    (pkgs.nix-update-script {
      extraArgs = [
        "--system"
        "aarch64-linux"
        "--version"
        "skip"
        "--flake"
      ];
    })
  ];

  extraInstallCommands =
    let
      contents = pkgs.appimageTools.extract { inherit pname version src; };
    in
    ''
      mkdir -p "$out/share/applications"
      mkdir -p "$out/share/lib/helium"
      cp -r ${contents}/opt/helium/locales "$out/share/lib/helium"
      cp -r ${contents}/usr/share/* "$out/share"
      cp "${contents}/${pname}.desktop" "$out/share/applications/"
      substituteInPlace $out/share/applications/${pname}.desktop --replace 'Exec=AppRun' 'Exec=${meta.mainProgram}'
    '';

  meta = {
    description = "Private, fast, and honest web browser based on Chromium";
    homepage = "https://github.com/imputnet/helium-chromium";
    changelog = "https://github.com/imputnet/helium-linux/releases/tag/${version}";
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
    license = lib.licenses.gpl3;
    mainProgram = "helium";
  };
}
