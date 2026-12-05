#!/bin/bash
# ctrlirl-firstboot.sh
#
# One-shot first-boot setup: applies apt updates, reloads udev rules,
# and restarts the ctrlirl service. Disables itself after completion.

set -e

LOG_TAG="ctrlirl-firstboot"

log() {
	echo "[$LOG_TAG] $*" | systemd-cat -t "$LOG_TAG" 2>/dev/null || echo "[$LOG_TAG] $*"
}

log "Starting first-boot setup."

# --- 1. Update apt package lists and upgrade installed packages ---
log "Updating package lists..."
apt-get update -y

log "Upgrading installed packages..."
DEBIAN_FRONTEND=noninteractive apt-get upgrade -y \
	-o Dpkg::Options::="--force-confdef" \
	-o Dpkg::Options::="--force-confold"

# --- 2. Reload udev rules and trigger device events ---
log "Reloading udev rules..."
udevadm control --reload-rules
udevadm trigger

# --- 3. Restart ctrlirl service ---
if systemctl is-enabled --quiet ctrlirl.service 2>/dev/null; then
	log "Restarting ctrlirl service..."
	systemctl restart ctrlirl.service || log "WARNING: failed to restart ctrlirl.service"
else
	log "ctrlirl.service not enabled, skipping restart."
fi

log "First-boot setup complete."

# Disable the service so it never runs again.
systemctl disable ctrlirl-firstboot.service 2>/dev/null || true