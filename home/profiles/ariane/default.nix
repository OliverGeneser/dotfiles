{
  self,
  inputs,
  config,
  lib,
  ...
}:
{
  imports = [
    # editors
    ../../editors/nvim

    # programs
    ../../programs
    ../../programs/dev
    ../../programs/design/inkscape.nix
    ../../programs/design/orca-slicer.nix
    ../../programs/design/superslicer.nix
    #../../programs/design/freecad.nix
    ../../programs/design/gimp.nix
    ../../programs/games
    ../../programs/wayland

    # services
    # ../../services/cinny.nix

    # media services
    ../../services/media/playerctl.nix
    # ../../services/media/spotifyd.nix

    # system services
    ../../services/system/syncthing.nix
    ../../services/system/tailray.nix
    ../../services/system/udiskie.nix

    ../../services/vpn/eduvpn.nix

    # wayland-specific
    ../../services/wayland/gammastep.nix
    #../../services/wayland/hyprpaper.nix
    ../../services/wayland/hypridle.nix
    ../../services/wayland/voxtype.nix
    # ../../services/wayland/wluma.nix

    # terminal
    ../../terminal/programs/aws.nix
    ../../terminal/programs/bat.nix
    ../../terminal/programs/bun.nix
    ../../terminal/programs/cli.nix
    ../../terminal/programs/ffmpeg.nix
    ../../terminal/programs/git.nix
    ../../terminal/programs/helm.nix
    ../../terminal/programs/htop.nix
    ../../terminal/programs/k9s.nix
    ../../terminal/programs/nix.nix
    ../../terminal/programs/nodejs.nix
    ../../terminal/programs/opencode.nix
    ../../terminal/programs/mcp.nix
    ../../terminal/programs/claude-code.nix
    ../../terminal/programs/codex.nix
    ../../terminal/programs/podman.nix
    ../../terminal/programs/skim.nix
    ../../terminal/programs/sqlite.nix
    ../../terminal/programs/ssh.nix
    ../../terminal/programs/temporal.nix
    ../../terminal/programs/turso.nix
    ../../terminal/programs/yazi
    ../../terminal/programs/xdg.nix

    # terminal emulators
    ../../terminal/emulators/ghostty.nix

    # terminal multiplexers
    ../../terminal/multiplexer/tmux.nix
  ];

  config = {
    home = {
      username = "olivergeneser";
      homeDirectory = "/home/olivergeneser";
      stateVersion = "23.11";
      extraOutputsToInstall = [
        "doc"
        "devdoc"
      ];
    };

    services.syncthing.settings = {
      devices = {
        "enterprise" = {
          id = "4NW7R3L-2MNRG2Q-AZFFT2P-33FI6L3-T3FYW3P-S3GE3MR-PLI3OKP-CJTAFQ5";
        };
        "thor" = {
          id = "PXNEEIO-OUUPKQ7-RJZ2UTW-UOBCO4L-2F73KMA-GZVIOGK-ASSV74C-RYUN7QE";
        };
      };

      folders = {
        # Name of folder in Syncthing, also the folder ID
        "dev" = {
          id = "rrk9d-szxeq";
          path = "~/dev"; # Which folder to add to Syncthing
          devices = [ "enterprise" ]; # Which devices to share the folder with
          type = "receiveonly";
        };
      };
    };

    terminal.programs.ssh = {
      withGSSAPI = true;
      extraHosts = {
        "thor" = {
          ForwardAgent = true;
          hostname = "thor";
          port = 22;
          user = "nixos";
          identityFile = "~/.ssh/id_ecdsa_sk";
          identitiesOnly = true;
        };
        "enterprise" = {
          ForwardAgent = true;
          hostname = "10.0.0.200";
          port = 22;
          user = "olivergeneser";
          identityFile = "~/.ssh/id_ecdsa_sk";
          identitiesOnly = true;
        };
        "ironman" = {
          ForwardAgent = true;
          hostname = "ironman";
          port = 22000;
          user = "oliverg";
          identityFile = "~/.ssh/id_ecdsa_sk";
          identitiesOnly = false;
        };
        "tunnelboy" = {
          ForwardAgent = true;
          hostname = "10.0.0.230";
          port = 22;
          user = "nixos";
          identityFile = "~/.ssh/id_ecdsa_sk";
          identitiesOnly = true;
        };
        "aiadm" = {
          hostname = "aiadm.cern.ch";
          user = "ogeneser";
        };
        "zenodo-*" = {
          hostname = "%h.cern.ch";
          user = "root";
          GSSAPIAuthentication = true;
          GSSAPIDelegateCredentials = true;
          setEnv = [ "TERM=xterm-256color" ];
          #setEnv = {
          #  TERM = "xterm-256color";
          #};
        };
        "zenodo-ops" = {
          requestTTY = true;
          remoteCommand = "tmux new-session -A -s oliver";
        };
      };
    };

    services.kanshi.settings = [
      {
        profile.name = "undocked";
        profile.outputs = [
          {
            criteria = "eDP-1";
            status = "enable";
            mode = null;
            position = null;
            scale = 1.0;
            transform = "normal";
          }
        ];
      }
      {
        profile.name = "docked-work-oliver";
        profile.outputs = [
          {
            criteria = "eDP-1";
            status = "enable";
            mode = null;
            scale = 1.0;
            transform = "normal";
            position = "6000,0";
          }
          {
            criteria = "Dell Inc. DELL P3425WE 6S0SY54";
            status = "enable";
            mode = "3440x1440@99.98Hz";
            scale = 1.0;
            transform = "normal";
            position = "2560,0";
          }
          {
            criteria = "Lenovo Group Limited LEN P27h-10 0x01010101";
            status = "enable";
            mode = "2560x1440@59.95Hz";
            scale = 1.0;
            transform = "normal";
            position = "0,0";
          }
        ];
      }
    ];
  };
}
