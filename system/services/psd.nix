{
  # Browser profile sync daemon; desktop-only.
  services.psd = {
    enable = true;
    resyncTimer = "10m";
  };
}
