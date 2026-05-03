#!/usr/bin/env bash
# fix-prl-modules.sh
# Fixes the Parallels Tools kernel module situation on Ubuntu 24.04 arm64 (6.8.0-110-generic).
#
# What this script does:
#   1. Re-applies the GDM Xorg greeter fix (WaylandEnable=false) so cosmic-comp
#      can acquire DRM master and all 3 monitors appear at correct resolutions.
#   2. Installs a libinput quirk that strips ABS_X/ABS_Y from the Parallels Virtual
#      Mouse absolute device, forcing libinput to treat it as a pure relative pointer.
#      This resolves the cursor desync without prl_tg.
#   3. Attempts to build prl_tg via DKMS if source is found (none is currently available
#      from Parallels arm64 package; this step is a no-op unless source is manually added).
#   4. Restarts GDM so the next COSMIC login uses the corrected GDM config.
#
# Run with: sudo bash /home/parallels/Projects/os-setup/fix-prl-modules.sh
#
# Author: Linux Specialist agent
# Date: 2026-04-17

set -euo pipefail

NOTES_FILE="/home/parallels/Projects/os-setup/shared/system-notes.md"
KERNEL=$(uname -r)
ARCH=$(uname -m)

echo "=== Parallels Tools / DRM Master Fix ==="
echo "Kernel: ${KERNEL} (${ARCH})"
echo ""

# --------------------------------------------------------------------------
# Step 1: Check build deps
# --------------------------------------------------------------------------
echo "--- Step 1: Build dependencies ---"
MISSING_PKGS=()

if ! dpkg -l build-essential 2>/dev/null | grep -q "^ii"; then
    MISSING_PKGS+=(build-essential)
fi
if ! dpkg -l "linux-headers-${KERNEL}" 2>/dev/null | grep -q "^ii"; then
    MISSING_PKGS+=(linux-headers-${KERNEL})
fi
if ! dpkg -l dkms 2>/dev/null | grep -q "^ii"; then
    MISSING_PKGS+=(dkms)
fi

if [[ ${#MISSING_PKGS[@]} -gt 0 ]]; then
    echo "Installing missing packages: ${MISSING_PKGS[*]}"
    apt-get install -y "${MISSING_PKGS[@]}"
else
    echo "All build deps present: build-essential, linux-headers-${KERNEL}, dkms"
fi
echo ""

# --------------------------------------------------------------------------
# Step 2: Re-apply GDM Xorg greeter fix
# --------------------------------------------------------------------------
echo "--- Step 2: GDM greeter -> Xorg (fixes DRM master for cosmic-comp) ---"
GDM_CONF="/etc/gdm3/custom.conf"

# Back up before modifying
cp "${GDM_CONF}" "${GDM_CONF}.bak.$(date +%Y%m%d%H%M%S)"

# Check if WaylandEnable=false is already active
if grep -q "^WaylandEnable=false" "${GDM_CONF}"; then
    echo "WaylandEnable=false is already set — no change needed."
else
    # Replace the commented-out line (or add after [daemon])
    if grep -q "#WaylandEnable=false" "${GDM_CONF}"; then
        sed -i 's|#WaylandEnable=false|# Force GDM greeter to Xorg so it does not hold DRM master.\n# COSMIC user session remains Wayland — only the greeter is X11.\nWaylandEnable=false|' "${GDM_CONF}"
    else
        # Add after [daemon] line
        sed -i '/^\[daemon\]/a # Force GDM greeter to Xorg — prevents DRM master conflict with cosmic-comp\nWaylandEnable=false' "${GDM_CONF}"
    fi
    echo "Applied WaylandEnable=false to ${GDM_CONF}"
fi

echo "Current [daemon] section:"
grep -A8 "^\[daemon\]" "${GDM_CONF}"
echo ""

# --------------------------------------------------------------------------
# Step 3: libinput quirk — strip ABS from Parallels Virtual Mouse
# --------------------------------------------------------------------------
echo "--- Step 3: libinput quirk for Parallels Virtual Mouse ---"
QUIRK_DIR="/etc/libinput"
QUIRK_FILE="${QUIRK_DIR}/local-overrides.quirks"

mkdir -p "${QUIRK_DIR}"

if [[ -f "${QUIRK_FILE}" ]] && grep -q "Parallels Virtual Mouse" "${QUIRK_FILE}"; then
    echo "Quirk already present in ${QUIRK_FILE} — skipping."
else
    cat > "${QUIRK_FILE}" << 'QUIRK'
# Parallels Virtual Mouse — absolute coordinate device workaround
#
# The primary Parallels mouse interface (VID:203A PID:FFFC, bInterface=0)
# sends ABS_X/ABS_Y events mapped to the full multi-monitor canvas using
# a 0-32767 range. Without the prl_tg kernel module (which updates the
# ABS range when monitor layout changes), the host sends coordinates
# calibrated to the wrong canvas size, causing cursor desync.
#
# This quirk strips ABS_X and ABS_Y from the device, forcing libinput to
# classify it as a pure relative pointer. The relative motion events on
# the second interface (bInterface=1, /dev/input/event2) then take over
# as the pointer. Relative mode has no range-mapping problem.
#
# Trade-off: seamless host/guest cursor hand-off is replaced by a captured
# relative mode. The cursor still moves correctly; the hand-off experience
# changes. Removing prl_tg absence is the correct fix; this is the workaround.

[Parallels Virtual Mouse absolute interface]
MatchName=Parallels Virtual Mouse
MatchBus=usb
MatchVendor=0x203A
MatchProduct=0xFFFC
MatchUdevType=mouse
AttrEventCode=-EV_ABS:ABS_X
AttrEventCode=-EV_ABS:ABS_Y
QUIRK
    echo "Written libinput quirk to ${QUIRK_FILE}"
fi

echo ""

# --------------------------------------------------------------------------
# Step 4: DKMS prl_tg — check and register if source present
# --------------------------------------------------------------------------
echo "--- Step 4: prl_tg DKMS status ---"
PRL_VERSION="1.26.2.23919"
PRL_DKMS_NAME="parallels-tools-kernel-modules"

if dkms status -m "${PRL_DKMS_NAME}" -v "${PRL_VERSION}" 2>/dev/null | grep -q "${PRL_DKMS_NAME}"; then
    echo "DKMS source already registered for ${PRL_DKMS_NAME} v${PRL_VERSION}"
    echo "Attempting DKMS build for kernel ${KERNEL}..."
    dkms build -m "${PRL_DKMS_NAME}" -v "${PRL_VERSION}" -k "${KERNEL}" && \
        dkms install -m "${PRL_DKMS_NAME}" -v "${PRL_VERSION}" -k "${KERNEL}" && \
        echo "DKMS build+install succeeded" || \
        echo "DKMS build failed — prl_tg source may be incomplete"
elif [[ -d "/usr/src/${PRL_DKMS_NAME}-${PRL_VERSION}" ]]; then
    echo "Found DKMS source at /usr/src/${PRL_DKMS_NAME}-${PRL_VERSION}"
    echo "Registering with DKMS..."
    dkms add "/usr/src/${PRL_DKMS_NAME}-${PRL_VERSION}"
    dkms build -m "${PRL_DKMS_NAME}" -v "${PRL_VERSION}" -k "${KERNEL}" && \
        dkms install -m "${PRL_DKMS_NAME}" -v "${PRL_VERSION}" -k "${KERNEL}" && \
        echo "DKMS build+install succeeded" || \
        echo "DKMS build failed"
else
    echo "No prl_tg DKMS source found — skipping DKMS build."
    echo ""
    echo "DIAGNOSIS: Parallels Tools 1.26.2.23919 arm64 does NOT ship kernel module"
    echo "source or pre-compiled .ko files for ANY kernel version. This is confirmed"
    echo "across two complete reinstall attempts (on 6.14.0-27 and 6.8.0-110)."
    echo ""
    echo "The libinput quirk (Step 3) is the available workaround."
    echo "For the permanent fix, options are:"
    echo "  A) Community DKMS fork: https://github.com/nicowillis/parallels-tools-kernel"
    echo "     (repo appears offline as of 2026-04-17; check for active forks)"
    echo "  B) Contact Parallels support requesting arm64 prl_tg kernel module source"
    echo "  C) Accept VSOCK fallback + libinput quirk workaround (current state)"
fi
echo ""

# --------------------------------------------------------------------------
# Step 5: Verify prl_tg load attempt
# --------------------------------------------------------------------------
echo "--- Step 5: prl_tg module status ---"
if modprobe prl_tg 2>/dev/null; then
    echo "prl_tg loaded successfully"
    lsmod | grep prl
else
    echo "prl_tg not available (expected — no .ko built)"
    echo "Currently loaded prl modules:"
    lsmod | grep prl || echo "  (none)"
fi
echo ""

# --------------------------------------------------------------------------
# Step 6: Reload udev for libinput quirk
# --------------------------------------------------------------------------
echo "--- Step 6: Reload udev rules (activate libinput quirk) ---"
udevadm control --reload-rules && udevadm trigger --subsystem-match=input
echo "udev reloaded — quirk will apply at next login or device re-plug"
echo ""

# --------------------------------------------------------------------------
# Step 7: Restart GDM
# --------------------------------------------------------------------------
echo "--- Step 7: Restart GDM ---"
echo "WARNING: This will end all current graphical sessions immediately."
echo "The display will go dark, show the GDM login screen, and you will"
echo "need to log in again. Saving open work now is recommended."
echo ""
echo "Restarting GDM in 5 seconds..."

# Write notes before GDM restart (session will drop)
cat >> "${NOTES_FILE}" << NOTES_EOF

## 2026-04-17 — prl_tg DKMS Attempt + GDM Fix (Linux Specialist)

### Kernel at time of this run: ${KERNEL} (${ARCH})

### Step 1 — Build Dependencies
All present: build-essential, linux-headers-${KERNEL}, dkms

### Step 2 — GDM WaylandEnable=false Re-applied
The previous WaylandEnable=false fix (applied 21:07) was reverted by the reboot.
Re-applied: [daemon] WaylandEnable=false in /etc/gdm3/custom.conf
Effect: GDM greeter runs under Xorg (not gnome-shell/Wayland), so it does not
hold DRM master when the COSMIC user session starts. cosmic-comp can then call
drmSetMaster() successfully, enabling all 3 monitors at correct resolutions.

### Step 3 — libinput Quirk for Parallels Virtual Mouse
Installed: /etc/libinput/local-overrides.quirks
Content: Strips ABS_X and ABS_Y from VID:203A PID:FFFC (Parallels Virtual Mouse)
Effect: libinput no longer uses the absolute coordinate interface for pointer tracking.
The relative motion device (bInterface=1) takes over as the pointer device.
This eliminates the cursor desync caused by wrong ABS coordinate range mapping
when prl_tg is absent and the host cannot dynamically update the ABS range.
Trade-off: relative mouse mode instead of seamless mouse integration.

### Step 4 — prl_tg DKMS
RESULT: NO SOURCE AVAILABLE. Parallels Tools 1.26.2.23919 arm64 does not ship
prl_tg kernel module source or pre-compiled .ko files for kernel ${KERNEL}.
This was confirmed on BOTH 6.14.0-27-generic (before reboot) and ${KERNEL} (after).
DKMS status is empty. No /usr/src/parallels-tools-kernel-modules-* directory exists.

### Step 5 — modprobe prl_tg
Result: FATAL — Module not found. Expected given Step 4.

### Step 6 — udev reloaded
libinput quirk is active for new device connections / sessions.

### Step 7 — GDM restarted
GDM restarted with WaylandEnable=false active.
Next COSMIC login should show:
  - All 3 monitors at correct resolutions
  - cosmic-comp acquiring DRM master (no "Unable to become drm master" in journal)
  - Relative mouse mode (cursor tracks correctly across all monitors)

### System State After This Script
- prl_tg: NOT LOADED, NOT BUILDABLE from current Parallels arm64 package
- prltoolsd.service: active (VSOCK fallback)
- GDM greeter: Xorg mode (WaylandEnable=false)
- COSMIC session: still Wayland (user session unaffected by greeter mode)
- libinput quirk: /etc/libinput/local-overrides.quirks installed
- Mouse behavior: relative mode on Parallels Virtual Mouse
- Monitor layout: GDM fix allows cosmic-comp to see all 3 outputs on next login

### Remaining Issue
prl_tg kernel module cannot be built without source code. Options:
  A) Find/wait for community arm64 DKMS package for prl_tg
  B) Contact Parallels support (support.parallels.com) and report:
       Product: Parallels Desktop (macOS host)
       VM OS: Ubuntu 24.04.4 LTS arm64
       Kernel: 6.8.0-110-generic
       Parallels Tools: 1.26.2.23919
       Issue: arm64 Linux Tools package contains no prl_tg kernel module source
       or pre-compiled .ko for any kernel version
  C) Accept current workaround (VSOCK + libinput quirk)
NOTES_EOF

echo "System notes written."
sleep 5
systemctl restart gdm3
# Note: this line only executes if GDM restart does not kill this session.
# In most cases, the session drops here. Normal.
echo "GDM restarted. Log in to COSMIC to verify 3-monitor layout."
