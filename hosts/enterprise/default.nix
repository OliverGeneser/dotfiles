{
  pkgs,
  self,
  # inputs,
  lib,
  ...
}:
{
  imports = [
    ./hardware-configuration.nix
    ./disks.nix
    ./hyprland.nix
    ./nvidia.nix
  ];

  environment = {
    systemPackages = with pkgs; [
      alsa-scarlett-gui
    ];
  };

  boot = {
    kernelPackages = lib.mkForce pkgs.linuxPackages_latest;
    supportedFilesystems = lib.mkForce [
      "btrfs"
      "ntfs"
    ];
    resumeDevice = "/dev/disk/by-label/nixos";
    # sudo btrfs inspect-internal map-swapfile -r /swap/swapfile
    kernelParams = [
      "resume_offset=533760"
    ];
  };

  # nh default flake
  environment.variables.NH_OS_FLAKE = "/home/olivergeneser/dotfiles";

  networking = {
    hostName = "enterprise";
    nftables.enable = true;
    # Dev servers (3000, 3005, 4200, 8080, 8081, ...) are not opened to the
    # LAN; reach them from other devices over the tailnet (tailscale0 is
    # trusted), e.g. http://enterprise:8081.
  };

  # Stationary home machine: keep announcing mDNS services.
  custom.network.avahi.publish = true;

  security.tpm2.enable = true;

  services = {
    # for SSD/NVME
    fstrim.enable = true;
  };
}
