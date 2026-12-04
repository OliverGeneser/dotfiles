{ config, osConfig, ... }:
{
  services.syncthing = {
    enable = true;

    overrideDevices = true; # overrides any devices added or deleted through the WebUI
    overrideFolders = true; # overrides any folders added or deleted through the WebUI

    # Localhost only. For remote access use an SSH tunnel:
    #   ssh -L 8384:127.0.0.1:8384 <host>
    guiAddress = "127.0.0.1:8384";

    guiCredentials = {
      username = config.home.username;
      # Decrypted by the system sops-nix module (see system/network/syncthing.nix).
      passwordFile = osConfig.sops.secrets.syncthing_ui_password.path;
    };
  };
}
