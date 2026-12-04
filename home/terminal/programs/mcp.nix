{ ... }:
{
  # Shared MCP servers consumed via `enableMcpIntegration` by
  # programs.opencode, programs.claude-code and programs.codex.
  # Every tool expands secrets differently, so the Context7 API key is added
  # per tool (opencode.nix, claude-code.nix, codex.nix), read from its sops
  # file. Nothing here may contain a secret: it ends up in the Nix store.
  programs.mcp = {
    enable = true;
    servers = {
      context7 = {
        url = "https://mcp.context7.com/mcp";
      };
      gh_grep = {
        url = "https://mcp.grep.app";
      };
    };
  };
}
