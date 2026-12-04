{
  services.printing = {
    enable = true;
    # cups-browsed auto-adds printers announced on the network and has had
    # remotely exploitable bugs (CVE-2024-47176 and friends). Print dialogs
    # still discover IPP Everywhere / driverless printers via CUPS itself.
    browsed.enable = false;
  };
}
