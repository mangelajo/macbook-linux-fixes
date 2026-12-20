#!/bin/bash
# Removes what install.sh installed. Doesn't change which GPU the firmware
# boots on: run "sudo gpu-switch --dedicated" first if you want that.
set -euo pipefail
sudo systemctl disable dgpu-off.service 2>/dev/null || true
sudo rm -f /usr/local/bin/gpu-mode-status /etc/systemd/system/dgpu-off.service \
  /usr/share/polkit-1/actions/es.ajo.gpu-mode.policy \
  /usr/lib/systemd/system-sleep/macbook-sleep-fixes
sudo rm -rf /usr/local/libexec/macbook-linux-fixes /usr/local/share/plasma/plasmoids/es.ajo.gpumode /var/lib/gpu-mode
sudo systemctl daemon-reload
echo "Removed. /usr/local/bin/gpu-switch was kept so you can still switch GPUs."
