{
  # Fingerprint as an alternative to the password for sudo, polkit and TTY
  # login. pam_fprintd falls back to the password when there is no reader,
  # no enrolled finger, or the scan times out. Enroll with `fprintd-enroll`
  # (prints are stored in /var/lib/fprint).
  services.fprintd.enable = true;

  # hyprlock talks to fprintd itself (home/programs/wayland/hyprlock.nix), so
  # password and fingerprint work in parallel. Through PAM it would wait for
  # a finger before accepting a typed password.
  security.pam.services.hyprlock.fprintAuth = false;
}
