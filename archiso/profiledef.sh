#!/usr/bin/env bash
# shellcheck disable=SC2034

iso_name="mikasasos"
iso_label="MIKASAOS_$(date +%Y%m)"
iso_publisher="MikasaOS <https://github.com/nopvi/MikasaOS>"
iso_application="MikasaOS Live"
iso_version="$(date +%Y.%m.%d)"
install_dir="arch"
buildmodes=('iso')
bootmodes=('bios.syslinux.mbr' 'bios.syslinux.eltorito'
           'uefi-x64.systemd-boot.esp' 'uefi-x64.systemd-boot.eltorito')
arch="x86_64"
pacman_conf="pacman.conf"
airootfs_image_type="squashfs"
airootfs_image_tool_options=('-comp' 'zstd' '-Xcompression-level' '15' '-b' '1M')
file_permissions=(
  ["/etc/shadow"]="0:0:400"
  ["/root"]="0:0:750"
  ["/etc/skel/.config/hypr/autostart.sh"]="0:0:755"
  ["/usr/local/bin/mikasa-firstboot"]="0:0:755"
  ["/usr/local/bin/mikasa-waydroid-init"]="0:0:755"
  ["/usr/local/bin/mikasa-wine-open"]="0:0:755"
)
