{
  pkgs,
  config,
  lib,
  ...
}:
{
  imports = [ ../../terminal/programs/python.nix ];

  config = {
    stylix.targets.neovim.enable = false;

    home.packages =
      with pkgs;
      [
        ripgrep
        fd
        # nvim-treesitter compiles its parsers, so a C toolchain is needed on
        # every host, including thor.
        gcc
        gnumake
        alejandra
      ]
      # web/dev formatters, only used on the workstations
      ++ lib.optionals (!config.custom.headless) [
        icu
        prettier
        prettierd
        # black
        blade-formatter
      ];

    programs.neovim = {
      enable = true;
      viAlias = true;
      vimAlias = true;
      defaultEditor = true;

      withRuby = false;
      withPython3 = false;

      initLua = ''
        require("config.lazy")
      '';
    };

    xdg.configFile."nvim/lua".source =
      config.lib.file.mkOutOfStoreSymlink "/home/${config.home.username}/dotfiles/home/editors/nvim/lua";
  };
}
