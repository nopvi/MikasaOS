# Autologin on tty1 starts Hyprland for the live session.
if [[ -z "${WAYLAND_DISPLAY:-}" && -z "${DISPLAY:-}" && "$(tty)" == "/dev/tty1" ]]; then
  if [[ ! -d "${HOME}/.config/hypr" && -d /etc/skel/.config/hypr ]]; then
    cp -a /etc/skel/.config "${HOME}/.config"
  fi
  exec Hyprland
fi
