#!/bin/bash
# Install without RPM (other distros, or to try it out). On Fedora, prefer:
#   sudo dnf copr enable mangelajo/macbook-linux-fixes
#   sudo dnf install macbook-linux-fixes macbook-linux-fixes-plasma
# Run as your normal user; it calls sudo. Options:
#   --force          install on a model other than MacBookPro11,3/11,5
#   --no-plasma      skip the KDE widget
set -euo pipefail
cd "$(dirname "$0")"
[ "$(id -u)" != 0 ] || { echo "Run as your normal user; the script calls sudo itself."; exit 1; }

force=0; plasma=1
for a in "$@"; do case "$a" in --force) force=1 ;; --no-plasma) plasma=0 ;; *) echo "unknown option $a"; exit 1 ;; esac; done

model=$(cat /sys/class/dmi/id/product_name 2>/dev/null || echo unknown)
kver=$(uname -r | cut -d. -f1-2)
echo "Model: $model   Kernel: $(uname -r)"
case "$model" in
  MacBookPro11,5|MacBookPro11,3) ;;
  *) [ $force = 1 ] || { echo "Tested on MacBookPro11,5 (11,3 should work). Re-run with --force to install anyway."; exit 1; } ;;
esac
[ -d /sys/firmware/efi ] || { echo "Not booted in EFI mode; gpu-switch needs EFI."; exit 1; }
if [ "$(printf '%s\n' 6.11 "$kver" | sort -V | head -1)" != 6.11 ]; then
  echo "Kernel $kver is older than 6.11; the firmware would power off the Intel GPU. Upgrade first."; exit 1
fi
grep -qw nomodeset /proc/cmdline && echo "WARNING: remove 'nomodeset' from the kernel command line, or no GPU driver can load."

target=install-core; [ $plasma = 1 ] && target=install
sudo make $target PREFIX=/usr/local UNITDIR=/etc/systemd/system POLKITDIR=/usr/share/polkit-1/actions STATEDIR=/var/lib/gpu-mode
command -v restorecon >/dev/null && sudo restorecon -R /usr/local /etc/systemd/system/dgpu-off.service /usr/lib/systemd/system-sleep /var/lib/gpu-mode 2>/dev/null || true
sudo systemctl daemon-reload
sudo systemctl enable dgpu-off.service
[ -s /var/lib/gpu-mode/next-boot ] || /usr/local/bin/gpu-mode-status | sed -n 's/^active=//p' | sudo tee /var/lib/gpu-mode/next-boot >/dev/null

echo "Installed. Restart Plasma (systemctl --user restart plasma-plasmashell) to see the GPU Mode tray icon."
