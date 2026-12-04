{
  config,
  osConfig,
  pkgs,
  ...
}:
let
  package = pkgs.codex;
in
{
  programs.codex = {
    enable = true;

    # Load only the Context7 key at launch, from its sops file, instead of it
    # being exported in every shell. The wrapper runs `bash -e`, so a missing
    # file must not abort startup.
    package = pkgs.symlinkJoin {
      name = "codex-${package.version}";
      inherit (package) version meta;
      paths = [ package ];
      nativeBuildInputs = [ pkgs.makeWrapper ];
      postBuild = ''
        wrapProgram $out/bin/codex \
          --run 'CONTEXT7_API_KEY="$(cat ${osConfig.sops.secrets.context7_api_key.path} 2>/dev/null || true)"; export CONTEXT7_API_KEY'
      '';
    };

    # Pulls shared servers from programs.mcp (see ./mcp.nix).
    enableMcpIntegration = true;

    # Codex sends env_http_headers values from the named environment variables.
    settings.mcp_servers.context7 = {
      inherit (config.programs.mcp.servers.context7) url;
      env_http_headers.CONTEXT7_API_KEY = "CONTEXT7_API_KEY";
    };
  };
}
