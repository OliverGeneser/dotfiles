{ lib, ... }:
{
  options.custom.headless = lib.mkOption {
    type = lib.types.bool;
    default = false;
    description = ''
      Machine without a graphical session (thor). Modules skip GUI-only
      extras such as image previewers and web formatters.
    '';
  };
}
