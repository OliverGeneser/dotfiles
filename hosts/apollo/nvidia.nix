{
  pkgs,
  config,
  lib,
  ...
}:
{
  # Enable OpenGL
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
    extraPackages = with pkgs; [
      libva
      libva-vdpau-driver
      libvdpau-va-gl
      nvidia-vaapi-driver

      # Intel
      intel-compute-runtime-legacy1
      intel-vaapi-driver

      libGL
    ];
  };

  programs.xwayland.enable = true;

  # Load nvidia driver for Xorg and Wayland
  services.xserver.videoDrivers = [
    "modesetting"
    "nvidia"
  ];

  # PRIME offload: the desktop, video decoding and GBM stay on the Intel iGPU;
  # only `nvidia-offload <app>` uses the NVIDIA GPU. Deliberately not set:
  # - LIBVA_DRIVER_NAME=nvidia / NVD_BACKEND: forced video decoding onto the
  #   dGPU (keeps it busy on battery); libva now autodetects the Intel driver.
  # - GBM_BACKEND=nvidia-drm: made GBM clients (incl. the compositor) use the
  #   dGPU.
  # - MOZ_DISABLE_RDD_SANDBOX: only needed for nvidia-vaapi in Firefox/Zen,
  #   and it disables a browser sandbox.
  # - WLR_*: wlroots-only, Hyprland ignores them.
  # - QT_AUTO_SCREEN_SCALE_FACTOR: was "2" (it's a 0/1 flag, and obsolete in Qt 6).
  environment.sessionVariables = {
    XDG_SESSION_TYPE = "wayland";

    GDK_BACKEND = "wayland,x11";
    SDL_VIDEODRIVER = "wayland";

    MOZ_ENABLE_WAYLAND = "1";

    CLUTTER_BACKEND = "wayland";

    # https://wiki.archlinux.org/title/Java
    #_JAVA_AWT_WM_NONREPARENTING = "1";
    #AWT_TOOLKIT = "MToolkit";

    QT_WAYLAND_DISABLE_WINDOWDECORATION = "1";
    QT_QPA_PLATFORM = "wayland";

    # Steam fixes https://www.reddit.com/r/linux_gaming/comments/zgrktp/raytracing_on_linux/
    #PROTON_HIDE_NVIDIA_GPU = "0";
    #PROTON_ENABLE_NVAPI = "1";
    #PROTON_ENABLE_NGX_UPDATER = "1";
    #VKD3D_CONFIG = "dxr,dxr11";
    #__GL_GSYNC_ALLOWED = "1";
    #__GL_VRR_ALLOWED = "1";
    #__GL_MaxFramesAllowed = "1";
    #XWAYLAND_NO_GLAMOR = "1"; # with this you'll need to use gamescope for gaming

    #WLR_DRM_NO_ATOMIC = "1";
    #WLR_USE_LIBINPUT = "1";
    #WLR_RENDERER_ALLOW_SOFTWARE = "1";
    #__NV_DISABLE_EXPLICIT_SYNC="1";
  };

  hardware.nvidia = {
    # Modesetting is required.
    modesetting.enable = true;

    # Nvidia power management. Experimental, and can cause sleep/suspend to fail.
    # Enable this if you have graphical corruption issues or application crashes after waking
    # up from sleep. This fixes it by saving the entire VRAM memory to /tmp/ instead
    # of just the bare essentials.
    powerManagement.enable = false;

    # Fine-grained power management. Turns off GPU when not in use.
    # Experimental and only works on modern Nvidia GPUs (Turing or newer).
    powerManagement.finegrained = false;

    # Use the NVidia open source kernel module (not to be confused with the
    # independent third-party "nouveau" open source driver).
    # Support is limited to the Turing and later architectures. Full list of
    # supported GPUs is at:
    # https://github.com/NVIDIA/open-gpu-kernel-modules#compatible-gpus
    # Only available from driver 515.43.04+
    # Currently alpha-quality/buggy, so false is currently the recommended setting.
    open = false;

    # Enable the Nvidia settings menu,
    # accessible via `nvidia-settings`.
    nvidiaSettings = true;

    # Optionally, you may need to select the appropriate driver version for your specific GPU.
    package = config.boot.kernelPackages.nvidiaPackages.stable;

    prime = {
      # Make sure to use the correct Bus ID values for your system!
      intelBusId = "PCI:0:2:0";
      nvidiaBusId = "PCI:1:0:0";
      # amdgpuBusId = "PCI:54:0:0"; For AMD GPU

      offload = {
        enable = true;
        enableOffloadCmd = true;
      };
    };
  };
}
