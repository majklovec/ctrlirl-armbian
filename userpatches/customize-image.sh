#!/bin/bash
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

# ============================================================
# Configuration
# ============================================================
HOSTNAME_VAL="ctrlirl"
BUILD_DIR="${HOME}/rk-gst-build"

# ============================================================
# 1. APT setup + single consolidated package install
# ============================================================
mkdir -p /etc/apt/keyrings
# Add the ctrlirl-coder apt repository (keyring + source list).
curl -fsSL https://majklovec.github.io/ctrlirl-coder/deb/ctrlirl-coder.asc \
	-o /etc/apt/keyrings/ctrlirl-coder.asc
echo "deb [signed-by=/etc/apt/keyrings/ctrlirl-coder.asc] https://majklovec.github.io/ctrlirl-coder/deb ctrlirl main" \
	>/etc/apt/sources.list.d/ctrlirl-coder.list

# Add the ctrlirl apt repository (keyring + source list).
curl -fsSL https://majklovec.github.io/ctrlirl/deb/ctrlirl.asc \
	-o /etc/apt/keyrings/ctrlirl.asc
echo "deb [signed-by=/etc/apt/keyrings/ctrlirl.asc] https://majklovec.github.io/ctrlirl/deb ctrlirl main" \
	>/etc/apt/sources.list.d/ctrlirl.list

apt-get update
apt-get upgrade -y

apt-get install -y --no-install-recommends \
	software-properties-common \
	nano build-essential git tcl libssl-dev nodejs npm usb-modeswitch \
	ca-certificates pkg-config cmake meson ninja-build \
	curl jq unzip \
	libv4l-0 libv4l-dev \
	libgstreamer1.0-dev \
	libgstreamer-plugins-base1.0-dev \
	libgstreamer-plugins-bad1.0-dev \
	gstreamer1.0-plugins-base \
	gstreamer1.0-plugins-good \
	gstreamer1.0-plugins-bad \
	gstreamer1.0-alsa \
	gstreamer1.0-plugins-ugly gstreamer1.0-libav \
	gstreamer1.0-gl \
	gstreamer1.0-tools \
	libdrm-dev \
	libx11-dev \
	libwayland-dev \
	libegl-dev \
	libgles-dev \
	v4l-utils \
	avahi-daemon avahi-utils libnss-mdns \
	nftables \
	dnsmasq \
	network-manager modemmanager \
	ctrlirl-coder ctrlirl

# ============================================================
# 2. Sanity checks (warn-only — never block the automated build)
# ============================================================
if git config --global --get-regexp '^url\..*\.insteadOf' >/dev/null 2>&1; then
	echo "WARNING: global git URL rewrite rules detected (may break github.com):"
	git config --global --get-regexp '^url\..*\.insteadOf'
fi

if [[ ! -e /dev/mpp_service || ! -e /dev/rga ]]; then
	echo "WARNING: /dev/mpp_service or /dev/rga not found (kernel: $(uname -r))."
	echo "         HW encode/RGA needs a Rockchip 6.1 vendor kernel; continuing anyway."
fi

# ============================================================
# 3. Build the Rockchip GStreamer stack from source
# ============================================================
mkdir -p "${BUILD_DIR}"
cd "${BUILD_DIR}"

# Components are installed straight into /usr, so each one's source clone
# + build tree is removed as soon as it is installed (frees space in the
# chroot while building and keeps the final image lean).
cleanup_component() {
	rm -rf "${BUILD_DIR}/$1"
}

# CERALIVE/gstreamer-rockchip is validated against one exact MPP + librga pair
# (its ci/mpp-pin.env). Newer MPP (rockchip-linux develop) rejects config keys
# the fork sets (e.g. tune:anti_flicker_str), so the libraries come from the
# same URL+SHA-256 pinned debs, not from a source build.
MPP_RELEASE_BASE=https://github.com/tsukumijima/mpp-rockchip/releases/download/v1.5.0-1-20250110-194af18
RGA_RELEASE_BASE=https://github.com/CERALIVE/librga/releases/download/1.10.5+ceralive.1
PINNED_DEBS=(
	"${MPP_RELEASE_BASE}/librockchip-mpp1_1.5.0-1_arm64.deb fe839d41010def25b2c096581815fd26214680bf9720fc47ff2c7afe501f6bcd"
	"${MPP_RELEASE_BASE}/librockchip-mpp-dev_1.5.0-1_arm64.deb aa38d6476ff4798623b37f09845436ab80d730f42c17e305f43ba7a892ee34fe"
	"${RGA_RELEASE_BASE}/librga2-ceralive_1.10.5+ceralive.1_arm64.deb 5f8ea1f259b95d5bf6fbe68edf03bf08820ab7bc8d4d17bfc1fc4a00344c7bb3"
	"${RGA_RELEASE_BASE}/librga-ceralive-dev_1.10.5+ceralive.1_arm64.deb 8dd35334ed1022ff8e64a86b3ac426abb847bf36f3ccff2746a658ccc0d8577a"
)
GST_ROCKCHIP_REPO=https://github.com/CERALIVE/gstreamer-rockchip
GST_ROCKCHIP_COMMIT=2a4d993807568335e731a66230482cddcc4d852c

install_mpp_rga() {
	echo "=== Installing pinned MPP 1.5.0 + CERALIVE librga ==="
	local dir="${BUILD_DIR}/pinned-debs" entry url sha deb
	local -a debs=()
	mkdir -p "${dir}"
	for entry in "${PINNED_DEBS[@]}"; do
		read -r url sha <<<"${entry}"
		deb="${dir}/${url##*/}"
		curl -fsSL --retry 3 -o "${deb}" "${url}"
		echo "${sha}  ${deb}" | sha256sum -c -
		debs+=("${deb}")
	done
	apt-get install -y --no-install-recommends "${debs[@]}"
	# Keep apt from swapping the validated pair for a distro/Armbian build.
	apt-mark hold librockchip-mpp1 librockchip-mpp-dev librga2-ceralive librga-ceralive-dev
	cleanup_component pinned-debs
}

build_gst_rockchip() {
	echo "=== Building gstreamer-rockchip (CERALIVE fork @ ${GST_ROCKCHIP_COMMIT:0:7}) ==="
	rm -rf gstreamer-rockchip
	git init -q gstreamer-rockchip
	git -C gstreamer-rockchip fetch -q --depth=1 "${GST_ROCKCHIP_REPO}" "${GST_ROCKCHIP_COMMIT}"
	git -C gstreamer-rockchip checkout -q FETCH_HEAD
	meson setup gstreamer-rockchip/build gstreamer-rockchip \
		--prefix=/usr --libdir=lib/aarch64-linux-gnu --buildtype=release \
		-Drockchipmpp=enabled -Drga=enabled
	ninja -C gstreamer-rockchip/build
	ninja -C gstreamer-rockchip/build install
	cleanup_component gstreamer-rockchip
}

build_libv4l_rkmpp() {
	echo "=== Building libv4l-rkmpp ==="
	rm -rf libv4l-rkmpp
	git clone --depth=1 https://github.com/JeffyCN/libv4l-rkmpp libv4l-rkmpp

	# --- fix: remove .mmap assignment that is not present in the
	#     standard libv4l_dev_ops struct shipped by libv4l-dev ---
	sed -i '/\.mmap = &plugin_mmap,/d' libv4l-rkmpp/src/libv4l-rkmpp.c

	meson setup libv4l-rkmpp/build libv4l-rkmpp \
		--prefix=/usr --libdir=lib/aarch64-linux-gnu --buildtype=release
	ninja -C libv4l-rkmpp/build
	ninja -C libv4l-rkmpp/build install
	cleanup_component libv4l-rkmpp
}

install_mpp_rga
build_gst_rockchip
build_libv4l_rkmpp

ldconfig

# Everything from ${BUILD_DIR} is now installed in /usr — remove the
# leftover build directory, the GStreamer plugin cache and the apt cache.
rm -rf "${BUILD_DIR}"
rm -rf "${HOME}/.cache/gstreamer-1.0"
apt-get clean
cd "${HOME}"

# ============================================================
# 4. Hostname
# ============================================================
echo "Setting hostname to ${HOSTNAME_VAL}..."
echo "${HOSTNAME_VAL}" >/etc/hostname
if grep -q "^127.0.1.1" /etc/hosts; then
	sed -i "s/^127.0.1.1.*/127.0.1.1\t${HOSTNAME_VAL}/" /etc/hosts
else
	printf '127.0.1.1\t%s\n' "${HOSTNAME_VAL}" >>/etc/hosts
fi
hostname "${HOSTNAME_VAL}" 2>/dev/null || true

# ============================================================
# 5. Avahi / mDNS
# ============================================================
systemctl enable avahi-daemon 2>/dev/null || true
sed -i 's/^hosts:.*/hosts:          files mdns4_minimal [NOTFOUND=return] dns myhostname/' \
	/etc/nsswitch.conf

# ============================================================
# 6. DNS via systemd-resolved
# ============================================================
mkdir -p /etc/systemd/resolved.conf.d
cat >/etc/systemd/resolved.conf.d/dns.conf <<'EOF'
[Resolve]
DNS=8.8.8.8 8.8.4.4
FallbackDNS=1.1.1.1
EOF
systemctl enable systemd-resolved 2>/dev/null || true

# ============================================================
# 9. Overlay (systemd, udev, etc.)
# ============================================================
if [ -d /tmp/overlay ]; then
	echo "Applying overlay files..."
	cp -r --no-preserve=ownership /tmp/overlay/. /

	# The deb does not ship the config directory; ctrlirl.service reads
	# /etc/ctrlirl/config.json, so make sure it exists in the image.
	mkdir -p /etc/ctrlirl

	# Fix permissions on custom udev rules & hwdb files
	if [ -d /tmp/overlay/etc/udev/rules.d ]; then
		find /etc/udev/rules.d -maxdepth 1 -type f -name '*.rules' -exec chmod 0644 {} +
	fi
	udevadm control --reload-rules && udevadm trigger

	# Enable any custom systemd services shipped in overlay/etc/systemd/system/
	# (excluding the eMMC installer and first-boot setup, handled below)
	if [ -d /tmp/overlay/etc/systemd/system ]; then
		for unit in /tmp/overlay/etc/systemd/system/*.service; do
			[ -e "$unit" ] || continue
			unit_name=$(basename "$unit")
			case "$unit_name" in
			ctrlirl-emmc-install.service | ctrlirl-firstboot.service) continue ;;
			esac
			systemctl enable "$unit_name" 2>/dev/null || true
		done
	fi

	# Install the first-boot setup script (apt updates, udev reload, ctrlirl
	# restart). It is enabled in section 9b so it runs once on first boot.
	install -m 0755 /tmp/overlay/usr/local/sbin/ctrlirl-firstboot.sh \
		/usr/local/sbin/ctrlirl-firstboot.sh
fi

# ============================================================
# 9a. First-login console policy + no root SSH login
# ============================================================
# Keep the tty1 wizard from taking the lock before SSH or serial setup.
if systemctl is-enabled --quiet armbian-firstrun-gui.service; then
	systemctl --no-reload disable armbian-firstrun-gui.service
fi
systemctl --no-reload mask armbian-firstrun-gui.service

# Disable root SSH login at image build time so it is never exposed, even
# before the first-login wizard runs.
SSHD_CONFIG=/etc/ssh/sshd_config
if [[ -f "${SSHD_CONFIG}" ]]; then
	if grep -qE '^[[:blank:]]*PermitRootLogin' "${SSHD_CONFIG}"; then
		sed -i -E 's|^[[:blank:]]*PermitRootLogin.*|PermitRootLogin no|' "${SSHD_CONFIG}"
	else
		printf '\n# Disabled by ctrlirl customize-image\nPermitRootLogin no\n' >>"${SSHD_CONFIG}"
	fi
else
	echo "WARNING: ${SSHD_CONFIG} not found; PermitRootLogin not disabled." >&2
fi

# Uncomment AcceptEnv LANG so locale env forwarding works out of the box.
if [[ -f "${SSHD_CONFIG}" ]]; then
	sed -i -E '/^[[:blank:]]*#[[:blank:]]*AcceptEnv[[:blank:]]+LANG/ s/^[[:blank:]]*#[[:blank:]]*//' "${SSHD_CONFIG}"
fi

# ============================================================
# 9b. First-boot setup service
# ============================================================
# Runs apt updates, reloads udev rules and restarts ctrlirl on first boot;
# the script disables the unit after it completes (no ConditionFirstBoot /
# machine-id games needed).
if [[ -x /usr/local/sbin/ctrlirl-firstboot.sh ]]; then
	systemctl enable ctrlirl-firstboot.service 2>/dev/null || true
fi

# ============================================================
# 10. eMMC-only: first-boot auto-installer
# ============================================================
if [[ "${BUILD_VARIANT:-sd}" == "emmc" ]]; then
	echo "Installing first-boot eMMC installer..."
	install -m 0755 /tmp/overlay/usr/local/sbin/ctrlirl-emmc-install.sh \
		/usr/local/sbin/ctrlirl-emmc-install.sh
	install -m 0644 /tmp/overlay/etc/systemd/system/ctrlirl-emmc-install.service \
		/etc/systemd/system/ctrlirl-emmc-install.service
	systemctl enable ctrlirl-emmc-install.service
fi

# ============================================================
# 11. Boot args (ifnames + rootfs safety net)
# ============================================================
sed -i 's/^extraargs=.*/& net.ifnames=0/' /boot/armbianEnv.txt

# The overlay ships board-specific u-boot args (overlays=hdmirx, fdtfile,
# usbstoragequirks). Machine-specific rootfs identifiers MUST NOT be baked
# in: each build gets a fresh fsuuid, and a stale rootdev=UUID=<build-board>
# pins the initramfs to a partition that does not exist ("Gave up waiting
# for root file system device" → busybox). The overlay file therefore ships
# no rootdev/rootfstype; if a future edit reintroduces them, strip them and
# let Armbian's generated boot script derive root from the actual fsuuid.
sed -i -e '/^rootdev=/d' -e '/^rootfstype=/d' /boot/armbianEnv.txt

# ============================================================
# 12. NetworkManager
# ============================================================
systemctl enable NetworkManager
systemctl enable nftables

# ============================================================
# 99. Summary
# ============================================================
echo "Customization complete (hostname: ${HOSTNAME_VAL}, variant: ${BUILD_VARIANT:-sd})."
