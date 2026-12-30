{
  pkgs,
  config,
  lib,
  ...
}:
{
  home.packages =
    with pkgs;
    [
      # archives
      zip
      unzip
      unrar

      # misc
      sshfs

      # utils
      curlie
      dust
      duf
      delta
      fd
      file
      jq
      jaq
      ripgrep
      gping

      act

      powertop
      lm_sensors
      plocate

      # trash
      gtrash
      trash-cli

      sd
      xcp

      lsof

      broot
      choose
      doggo
      dysk
      entr
      erdtree
      gdu
      gping
      grex
      hyperfine
      hexyl
      jqp
      jnv
      ouch
      procs
      tokei
      plocate
      #tailspin
      yq-go
      viddy

      eas-cli

      wget

      (if config.custom.headless then ghostscript_headless else ghostscript)

      qrencode
    ]
    # Desktop notifications and terminal image previewers.
    ++ lib.optionals (!config.custom.headless) (
      with pkgs;
      [
        libnotify
        chafa
        viu
        ueberzugpp
      ]
    );

  programs = {
    eza.enable = true;
    fzf = {
      enable = true;
      enableBashIntegration = config.programs.bash.enable;
      enableZshIntegration = config.programs.zsh.enable;
    };

    ssh = {
      enable = true;
    };
  };
}
