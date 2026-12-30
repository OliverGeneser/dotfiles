{ pkgs, ... }:
{
  # Extra nix-ld libraries for desktop/laptop hosts: graphics/X11 and audio
  # (e.g. for the Android emulator). Headless servers skip these.
  programs.nix-ld.libraries = with pkgs; [
    libGL
    libsm
    libice
    libx11
    libdrm
    libxcb
    libXi
    libXext
    libxkbfile
    pulseaudio
  ];
}
