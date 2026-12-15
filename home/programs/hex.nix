{ inputs, ... }:
{
  imports = [ inputs.hex.homeManagerModules.default ];

  programs.hex = {
    enable = true;
    autostart = true;
  };
}
