{
  config,
  osConfig,
  pkgs,
  ...
}:
let
  package = pkgs.claude-code;
in
{
  programs.claude-code = {
    enable = true;

    # Load only the Context7 key at launch, from its sops file, instead of it
    # being exported in every shell. The wrapper runs `bash -e`, so a missing
    # file must not abort startup.
    package = pkgs.symlinkJoin {
      name = "claude-code-${package.version}";
      inherit (package) version meta;
      paths = [ package ];
      nativeBuildInputs = [ pkgs.makeWrapper ];
      postBuild = ''
        wrapProgram $out/bin/claude \
          --run 'CONTEXT7_API_KEY="$(cat ${osConfig.sops.secrets.context7_api_key.path} 2>/dev/null || true)"; export CONTEXT7_API_KEY'
      '';
    };

    # Pulls shared servers from programs.mcp (see ./mcp.nix).
    enableMcpIntegration = true;

    # Claude expands ${VAR} in its MCP config, so the key stays out of the store.
    mcpServers.context7 = {
      type = "http";
      inherit (config.programs.mcp.servers.context7) url;
      headers.CONTEXT7_API_KEY = "\${CONTEXT7_API_KEY}";
    };
  };
}
