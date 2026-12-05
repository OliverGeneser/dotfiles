{
  config,
  inputs,
  lib,
  osConfig,
  pkgs,
  self,
  ...
}:
let
  # opencode substitutes {file:path} in its config at startup (trimmed), so
  # secrets are read from their sops files instead of the environment.
  secretFile = name: "{file:${osConfig.sops.secrets.${name}.path}}";
in
{
  programs.opencode = {
    enable = true;

    # Shared MCP servers from ./mcp.nix (context7, gh_grep).
    enableMcpIntegration = true;

    # stylix still sets `tui.theme`, but OpenCode 2 ignores tui.json. The
    # stylix theme file is still installed and selected via cli.json.
    tui = lib.mkForce { };

    package =

      let
        opencodePkg = inputs.opencode.packages.${pkgs.stdenv.hostPlatform.system}.default;
      in
      opencodePkg.overrideAttrs (old: {
        node_modules = old.node_modules.override {
          hash = "sha256-mdDpx06d+ua9sjCe5WP1Y+e2CiO0ucWsORkNVeZ/+3g=";
        };
      });

    settings = {
      autoupdate = false;
      plugins = [ ];

      # Overrides the shared ./mcp.nix entry to add the API key.
      mcp.context7 = {
        type = "remote";
        inherit (config.programs.mcp.servers.context7) url;
        headers.CONTEXT7_API_KEY = secretFile "context7_api_key";
      };

      provider = {
        cern-litellm = {
          npm = "@ai-sdk/openai-compatible";
          name = "CERN LiteLLM";
          options = {
            baseURL = secretFile "litellm_api_url";
            apiKey = secretFile "litellm_api_key";
          };
          models = {
            "gpt-5.6-sol" = {
              "name" = "GPT-5.6 Sol";
            };
            "gpt-5.6-terra" = {
              "name" = "GPT-5.6 Terra";
            };
            "gpt-5.6-luna" = {
              "name" = "GPT-5.6 Luna";
            };
          };
        };
      };
    };
  };
}
