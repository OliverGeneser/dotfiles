{
  self,
  inputs,
  ...
}:
{
  flake.nixosConfigurations =
    let
      # shorten paths
      inherit (inputs.nixpkgs.lib) nixosSystem;

      homeImports = import "${self}/home/profiles";

      mod = "${self}/system";
      # get the basic config to build on top of
      inherit (import mod) laptop desktop server;

      # get these into the module system
      specialArgs = { inherit inputs self; };
    in
    {
      enterprise = nixosSystem {
        inherit specialArgs;
        modules = desktop ++ [
          ./enterprise
          "${mod}/core/lanzaboote.nix"

          "${mod}/programs/gamemode.nix"
          "${mod}/programs/hyprland"
          "${mod}/programs/games.nix"

          "${mod}/network/syncthing.nix"

          "${mod}/services/vpn.nix"
          "${mod}/services/postgres.nix"
          "${mod}/services/location.nix"

          {
            home-manager = {
              users.olivergeneser.imports = homeImports."olivergeneser@enterprise";
              extraSpecialArgs = specialArgs;
            };
          }
        ];
      };

      apollo = nixosSystem {
        inherit specialArgs;
        modules = laptop ++ [
          ./apollo
          "${mod}/core/lanzaboote.nix"

          "${mod}/programs/gamemode.nix"
          "${mod}/programs/hyprland"
          "${mod}/programs/games.nix"

          "${mod}/network/syncthing.nix"

          "${mod}/services/vpn.nix"
          "${mod}/services/location.nix"

          {
            home-manager = {
              users.olivergeneser.imports = homeImports."olivergeneser@apollo";
              extraSpecialArgs = specialArgs;
            };
          }
        ];
      };

      ariane = nixosSystem {
        inherit specialArgs;
        modules = laptop ++ [
          ./ariane
          "${mod}/core/lanzaboote.nix"

          "${mod}/programs/gamemode.nix"
          "${mod}/programs/hyprland"
          "${mod}/programs/games.nix"

          "${mod}/network/syncthing.nix"

          "${mod}/services/vpn.nix"
          "${mod}/services/location.nix"

          {
            home-manager = {
              users.olivergeneser.imports = homeImports."olivergeneser@ariane";
              extraSpecialArgs = specialArgs;
            };
          }
        ];
      };

      athena = nixosSystem {
        inherit specialArgs;
        modules = server ++ [
          ./athena

          {
            home-manager = {
              users.nixos.imports = homeImports.athena;
              extraSpecialArgs = specialArgs;
            };
          }
        ];
      };

      thor = nixosSystem {
        inherit specialArgs;
        modules = server ++ [
          ./thor
          #"${mod}/core/lanzaboote.nix"

          # Media/homelab services
          "${mod}/hardware/vaapi.nix"
          "${mod}/network/avahi.nix"
          "${mod}/services"
          "${mod}/services/gitea.nix"
          "${mod}/services/gitea-mirror.nix"
          "${mod}/services/homepage.nix"
          "${mod}/services/immich.nix"
          "${mod}/services/jellyfin.nix"
          "${mod}/services/pipewire.nix"
          "${mod}/services/signal-notify.nix"
          "${mod}/services/rex.nix"
          "${mod}/services/signal-reporting-bot.nix"
          "${mod}/services/smartd.nix"
          "${mod}/services/traefik.nix"
          "${mod}/services/virtualisation/podman"
          "${mod}/services/virtualisation/gluetun"

          "${mod}/network/syncthing.nix"

          "${mod}/services/vpn.nix"
          "${mod}/services/postgres.nix"
          "${mod}/services/syncthing.nix"
          "${mod}/services/location.nix"

          {
            home-manager = {
              users.nixos.imports = homeImports.server;
              extraSpecialArgs = specialArgs;
            };
          }
        ];
      };
    };
}
