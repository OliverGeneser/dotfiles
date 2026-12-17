{ inputs, ... }: {
  imports = [ inputs.nixcord.homeModules.nixcord ];

  # Stylix's nixcord target still reads the old `discord.equicord.enable`
  # option, which the current nixcord no longer defines.
  stylix.targets.nixcord.enable = false;

  programs.nixcord = {
    enable = true;
    vesktop = {
      enable = true;
      #useSystemVencord = false;
    };
    #quickCss = "some CSS"; # quickCSS file
    config = {
      #   useQuickCss = true; # use out quickCSS
      # themeLinks = [
      # or use an online theme
      #    "https://raw.githubusercontent.com/link/to/some/theme.css"
      #   ];
      #     frameless = true; # set some Vencord options
      #      plugins = {
      #     hideAttachments.enable = true; # Enable a Vencord plugin
      #      ignoreActivities = {
      # Enable a plugin and set some options
      #     enable = true;
      #       ignorePlaying = true;
      #      ignoreWatching = true;
      #ignoredActivities = ["someActivity"];
      #  };
      #};
    };
    ##extraConfig = {
    # Some extra JSON config here
    # ...
    # };
  };
}
