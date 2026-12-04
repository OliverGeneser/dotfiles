{ pkgs, ... }: {
  programs.gamemode = {
    enable = true;
    settings = {
      general = {
        softrealtime = "auto";
        renice = 15;
      };
      custom =
        let
          qs = "${pkgs.quickshell}/bin/qs";
        in
        {
          start = "${qs} ipc call notifications disable";
          end = "${qs} ipc call notifications enable";
        };
    };
  };

  # PipeWire low latency (nix-gaming's pipewireLowLatency) was imported but
  # disabled, so the input was dropped. If you want it back, NixOS can do it
  # natively via services.pipewire.extraConfig.pipewire."92-low-latency".
}
