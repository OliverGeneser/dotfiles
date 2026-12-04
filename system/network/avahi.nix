{ config, lib, ... }:
{
  options.custom.network.avahi.publish = lib.mkOption {
    type = lib.types.bool;
    default = false;
    description = ''
      Announce this machine's mDNS domain and user-registered services.
      Off by default so laptops don't advertise themselves on untrusted
      networks; resolving .local names (printers etc.) works either way.
    '';
  };

  config = {
    # network discovery, mDNS
    services.avahi = {
      enable = true;
      nssmdns4 = true;
      settings.publish = lib.mkIf config.custom.network.avahi.publish {
        disable-publishing = false;
        publish-domain = true;
        disable-user-service-publishing = false;
      };
    };
  };
}
