{
  pkgs,
  lib,
  ...
}:
{
  imports = [
    ./hardware-configuration.nix
    ./disks.nix
  ];

  custom = {
    user.name = "nixos";
  };

  boot = {
    supportedFilesystems = lib.mkForce [ "btrfs" ];
  };

  environment = {
    # nh default flake
    variables.NH_OS_FLAKE = "/home/nixos/dotfiles";

    systemPackages = with pkgs; [
      git
    ];
  };

  networking = {
    hostName = "athena";
    nftables.enable = true;
  };

  services = {
    # for SSD/NVME
    fstrim.enable = true;
  };

  system.core.impermanence = {
    encryption = false;
  };
}
