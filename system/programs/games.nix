{
  pkgs,
  inputs,
  ...
}:
{
  imports = [
    inputs.custom-udev-rules.nixosModule
  ];

  hardware = {
    xpadneo.enable = true;
    xone.enable = true;
  };

  boot.kernel.sysctl = {
    # 20-shed.conf
    "kernel.sched_cfs_bandwidth_slice_us" = 3000;
    # 20-net-timeout.conf
    # This is required due to some games being unable to reuse their TCP ports
    # if they're killed and restarted quickly - the default timeout is too large.
    "net.ipv4.tcp_fin_timeout" = 5;
    # 30-vm.conf
    # USE MAX_INT - MAPCOUNT_ELF_CORE_MARGIN.
    # see comment in include/linux/mm.h in the kernel tree.
    "vm.max_map_count" = 2147483642;
  };

  programs = {
    gamescope = {
      enable = true;
      enableWsi = true;
      capSysNice = true;
      args = [
        "--adaptive-sync" # VRR support
        "--hdr-enabled"
        "--rt"
        "--expose-wayland"
      ];
    };

    steam = {
      enable = true;
      # No dedicated game servers are hosted here; keep 27015 closed.
      dedicatedServer.openFirewall = false;
      remotePlay.openFirewall = true;

      extraCompatPackages = [
        pkgs.proton-ge-bin
      ];

      gamescopeSession = {
        enable = true;
        args = [
          "--rt"
          "--expose-wayland"
        ];
      };
    };
  };

  services.udev.customRules =
    let
      modprobe = "${pkgs.kmod}/bin/modprobe";
      sh = "${pkgs.runtimeShell}";
    in
    [
      {
        name = "99-8bitdo-xinput";
        rules = ''
          ACTION=="add", ATTRS{idVendor}=="2dc8", ATTRS{idProduct}=="310a", RUN+="${modprobe} xpad", RUN+="${sh} -c 'echo 2dc8 310a > /sys/bus/usb/drivers/xpad/new_id'"
        '';
      }
    ];

  # prismlauncher is installed from nixpkgs in home/programs/games.

  # CS2 on Vulkan is locked to the native resolution; csgo-vulkan-fix fakes
  # 1280x960 (4:3 stretched). CS2 launch options must match:
  #   -vulkan -window -w 1280 -h 960
  # then fullscreen the game manually.
  custom.hyprland =
    let
      csgoBase = inputs.hyprland-plugins.packages.${pkgs.stdenv.hostPlatform.system}.csgo-vulkan-fix;
      csgoFixed = csgoBase.overrideAttrs (old: {
        postPatch = (old.postPatch or "") + ''
          # Hyprland refactored several classes into namespaces; upstream
          # hyprland-plugins still uses the old paths/names, so fix it here.
          # --replace (not --replace-fail) keeps this forward-compatible if
          # upstream fixes the source.
          substituteInPlace main.cpp \
            --replace 'hyprland/src/managers/SeatManager.hpp' 'hyprland/src/seat/SeatManager.hpp'
          # CSeatManager -> Seat::CSeatManager
          if ! grep -q 'using Seat::CSeatManager' main.cpp; then
            sed -i '/#include "globals.hpp"/a using Seat::CSeatManager;' main.cpp
          fi
          # CXWaylandSurface -> XWayland::CXWaylandSurface
          if ! grep -q 'using XWayland::CXWaylandSurface' main.cpp; then
            sed -i '/#include "globals.hpp"/a using XWayland::CXWaylandSurface;' main.cpp
          fi
          # g_pHyprRenderer -> Render::renderer()
          substituteInPlace main.cpp \
            --replace 'g_pHyprRenderer->' 'Render::renderer()->'
          # Hyprland 0.57 moved damage helpers to Monitor::Damage
          if ! grep -q 'hyprland/src/output/Damage.hpp' main.cpp; then
            sed -i '/#include "globals.hpp"/i #include <hyprland/src/output/Damage.hpp>' main.cpp
          fi
          substituteInPlace main.cpp \
            --replace 'Render::renderer()->damageMonitor' 'Monitor::Damage::monitor' \
            --replace 'Render::renderer()->damageWindow' 'Monitor::Damage::window'
        '';
      });
    in
    {
      plugins = [ csgoFixed ];
      pluginConfig = ''
        if hl.plugin.csgo_vulkan_fix then
          hl.config({ plugin = { csgo_vulkan_fix = { fix_mouse = true } } })
          hl.plugin.csgo_vulkan_fix.vkfix_app({ app = "cs2", w = 1280, h = 960 })
        end
      '';
    };
}
