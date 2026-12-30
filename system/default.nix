let
  server = [
    ./core
    ./core/boot.nix
    ./core/server.nix

    ./hardware/fwupd.nix

    ./network
    ./network/tailscale.nix

    ./programs/home-manager.nix

    ./services/openssh.nix
  ];

  desktop = [
    ./core
    ./core/boot.nix
    ./core/theme.nix

    ./hardware/brightness.nix
    ./hardware/bluetooth.nix
    ./hardware/fwupd.nix
    ./hardware/logitech.nix

    ./network
    ./network/avahi.nix
    ./network/tailscale.nix

    ./nix/nix-ld-desktop.nix

    ./programs

    ./services
    ./services/openssh.nix
    ./services/greetd.nix
    ./services/pipewire.nix
    ./services/printing.nix
    ./services/psd.nix
    # ./services/virtualisation/docker
    ./services/virtualisation/podman
    ./services/yubikey.nix
  ];

  laptop = desktop ++ [
    ./hardware/bluetooth.nix
    ./hardware/fingerprint.nix

    ./services/backlight.nix
    ./services/power.nix
  ];

in
{
  inherit desktop laptop server;
}
