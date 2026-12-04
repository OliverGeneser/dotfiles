{
  config,
  lib,
  ...
}:
{
  assertions = [
    {
      assertion =
        let
          kex = config.services.openssh.settings.KexAlgorithms or null;
          allowed = [
            "mlkem768x25519-sha256"
            "sntrup761x25519-sha512"
            "sntrup761x25519-sha512@openssh.com"
          ];
        in
        kex != null && builtins.length kex > 0 && lib.all (a: builtins.elem a allowed) kex;
      message = "sshd must force post-quantum KEX only (mlkem768x25519-sha256, sntrup761x25519-sha512). Remove classical algorithms from services.openssh.settings.KexAlgorithms.";
    }
  ];

  services = {
    openssh = {
      enable = true;
      ports = [ 22 ];

      allowSFTP = true;

      settings = {
        PasswordAuthentication = false;
        # With UsePAM, keyboard-interactive would still allow password logins
        # through PAM even though PasswordAuthentication is off.
        KbdInteractiveAuthentication = false;
        PubkeyAuthentication = true;
        PermitRootLogin = "no";
        StreamLocalBindUnlink = "yes";
        KexAlgorithms = [
          "mlkem768x25519-sha256"
        ];
      };
    };

    fail2ban = {
      enable = true;

      ignoreIP = [
        "127.0.0.1/8"
        "::1"

        # Your Tailscale devices
        "100.120.223.24" # thor
        "100.101.50.22" # ariane
        "100.125.40.82" # enterprise-1
        "100.70.227.58" # pixel-10-pro
        "100.78.211.15" # living-room-tv
        "100.94.64.22" # pixel-10-pro-xl
        "100.80.169.74" # pixel-10
      ];
    };
  };

  networking.firewall.allowedTCPPorts = [ 22 ];

  users.users = {
    ${config.custom.user.name}.openssh.authorizedKeys.keys = [
      "sk-ecdsa-sha2-nistp256@openssh.com AAAAInNrLWVjZHNhLXNoYTItbmlzdHAyNTZAb3BlbnNzaC5jb20AAAAIbmlzdHAyNTYAAABBBGC3EOmZkrcXn3E9+xUAVxWsgWIDjPDFn6HPt/IAzkWnGa00XtfkcuLijMohxny+Lw/U8gIPs67vqSC8tR2ITowAAAAEc3NoOg== hello@geneser.xyz"
    ];
  };
}
