{ pkgs, ... }: {
  programs.nix-ld = {
    enable = true;

    # Sets up all the libraries to load. Graphical/audio libraries live in
    # nix-ld-desktop.nix so headless servers don't pull them in.
    libraries = with pkgs; [
      stdenv.cc.cc # commonly needed
      stdenv.cc.cc.lib # commonly needed
      glib
      zlib # commonly needed
      openssl # commonly needed

      nss
      nspr
      expat
      libbsd
      libpng
    ];
  };
}
