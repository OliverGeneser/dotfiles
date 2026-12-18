{
  pkgs,
  ...
}:
{
  imports = [
    # editors
    ../../editors/nvim

    # terminal
    ../../terminal/programs/bat.nix
    ../../terminal/programs/cli.nix
    ../../terminal/programs/git.nix
    ../../terminal/programs/htop.nix
    ../../terminal/programs/nix.nix
    ../../terminal/programs/ssh.nix
    ../../terminal/multiplexer/tmux.nix

    # AI harnesses
    ../../terminal/programs/mcp.nix
    ../../terminal/programs/opencode.nix
    ../../terminal/programs/claude-code.nix
    ../../terminal/programs/codex.nix
  ];

  config = {
    custom.headless = true;

    home = {
      username = "nixos";
      homeDirectory = "/home/nixos";
      stateVersion = "23.11";

      # Only ghostty's terminfo, so SSH sessions from ghostty render correctly
      # (the full ghostty pulls in GTK).
      packages = [ pkgs.ghostty.terminfo ];
    };
  };
}
