{ inputs, ... }: {
  imports = [
    inputs.home-manager.nixosModules.default
  ];

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;

    # Files in the way of a managed file (e.g. a config an app rewrote) are
    # moved to `<file>.hm-backup`. Home Manager adds the dot itself.
    backupFileExtension = "hm-backup";
    # Without this, an existing backup makes the whole activation fail, which
    # silently leaves every Home Manager change undeployed.
    overwriteBackup = true;
  };
}
