{ pkgs, ... }:
pkgs.writeShellApplication {
  name = "update-pinned-images";
  runtimeInputs = with pkgs; [
    coreutils
    git
    gnugrep
    skopeo
  ];
  text = builtins.readFile ./update-pinned-images.sh;
}
