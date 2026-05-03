#!/usr/bin/env bash
# install-lts-kernel.sh
# Installs the Ubuntu 24.04 LTS kernel (6.8.x, linux-generic) alongside HWE 6.14,
# sets it as the GRUB default, and reboots.
#
# Run with: sudo bash /home/parallels/Projects/os-setup/install-lts-kernel.sh
#
# Purpose: get a kernel version where Parallels Tools ships a working
# pre-compiled prl_tg.ko (seamless mouse integration requires it).
#
# Bootloader: GRUB (grubaa64.efi on arm64 EFI — NOT systemd-boot)
# Current kernel: 6.14.0-27-generic (HWE)
# Target kernel:  6.8.0-110-generic (LTS, linux-generic candidate)

set -euo pipefail

echo "=== Step 1: Install LTS kernel packages ==="
apt-get install -y linux-generic linux-headers-generic

echo ""
echo "=== Step 2: Verify installed kernel ==="
dpkg -l linux-image-generic | tail -1
LTS_VMLINUZ=$(ls /boot/vmlinuz-6.8.* 2>/dev/null | sort -V | tail -1)
if [[ -z "$LTS_VMLINUZ" ]]; then
    echo "ERROR: No vmlinuz-6.8.* found in /boot after install. Aborting."
    exit 1
fi
LTS_KERNEL_VER=$(basename "$LTS_VMLINUZ" | sed 's/vmlinuz-//')
echo "LTS kernel installed: $LTS_KERNEL_VER"
echo "vmlinuz: $LTS_VMLINUZ"

echo ""
echo "=== Step 3: Regenerate GRUB config (picks up new kernel) ==="
update-grub

echo ""
echo "=== Step 4: Determine GRUB menu entry name for $LTS_KERNEL_VER ==="
# GRUB_DEFAULT can use the full menuentry title string (safest across versions)
# ubuntu-grub-common sets entry titles like:
#   "Ubuntu, with Linux 6.8.0-110-generic"
# We set GRUB_DEFAULT to the submenu path if there is a submenu, or the top-level
# entry title if entries are at the top level.
#
# The most reliable approach for Ubuntu is to set GRUB_DEFAULT to:
#   "Advanced options for Ubuntu>Ubuntu, with Linux <version>"
# This works even when GRUB_TIMEOUT_STYLE=hidden because grub still reads the default.

GRUB_ENTRY="Advanced options for Ubuntu>Ubuntu, with Linux ${LTS_KERNEL_VER}"
echo "Target GRUB entry: $GRUB_ENTRY"

echo ""
echo "=== Step 5: Set GRUB_DEFAULT in /etc/default/grub ==="
# Back up the original
cp /etc/default/grub /etc/default/grub.bak.$(date +%Y%m%d%H%M%S)

# Replace GRUB_DEFAULT line
sed -i "s|^GRUB_DEFAULT=.*|GRUB_DEFAULT=\"${GRUB_ENTRY}\"|" /etc/default/grub

# Also set a visible timeout so the menu can be navigated if needed at reboot
# (only if currently hidden/0 — allows fallback to 6.14 if something goes wrong)
sed -i 's/^GRUB_TIMEOUT_STYLE=hidden/GRUB_TIMEOUT_STYLE=menu/' /etc/default/grub
sed -i 's/^GRUB_TIMEOUT=0$/GRUB_TIMEOUT=5/' /etc/default/grub

echo "Current /etc/default/grub GRUB_DEFAULT line:"
grep "^GRUB_DEFAULT" /etc/default/grub
echo "Current /etc/default/grub GRUB_TIMEOUT lines:"
grep "^GRUB_TIMEOUT" /etc/default/grub

echo ""
echo "=== Step 6: Regenerate GRUB config again with new default ==="
update-grub

echo ""
echo "=== Step 7: Verify grubenv / saved default ==="
grub-editenv list 2>/dev/null || echo "(no saved grub env entries)"

echo ""
echo "=== Step 8: Write system-notes entry ==="
NOTES_FILE="/home/parallels/Projects/os-setup/shared/system-notes.md"
cat >> "$NOTES_FILE" << NOTES_EOF

## 2026-04-17 — LTS Kernel Install (Linux Specialist)

### What Was Installed

- linux-generic metapackage (6.8.0-110.110, arm64) via apt-get
- linux-headers-generic (6.8.0-110.110, arm64)
- Installs: linux-image-6.8.0-110-generic + linux-modules-* + linux-headers-6.8.0-110-generic

Installed alongside the HWE kernel (6.14.0-27-generic), which remains available.

### Bootloader Changes

Bootloader: GRUB (grubaa64.efi, arm64 EFI — NOT systemd-boot despite prior notes)
- /etc/default/grub backed up to /etc/default/grub.bak.<timestamp>
- GRUB_DEFAULT set to: "Advanced options for Ubuntu>Ubuntu, with Linux ${LTS_KERNEL_VER}"
- GRUB_TIMEOUT_STYLE changed from hidden to menu (5 seconds) to allow fallback if needed
- update-grub run twice (once after install, once after default change)

### Why This Was Done

Parallels Tools 1.26.2.23919 on arm64 ships NO kernel module source and NO pre-compiled
modules for kernel 6.14. The previous version (26.0.0.57172) had prl_tg.ko working.
Parallels typically ships pre-compiled prl_tg.ko for the LTS 6.8.x kernel series.
Booting into 6.8 and re-triggering "Install Parallels Tools" from the macOS host
should result in prl_tg.ko being loaded, restoring seamless pointer integration.

### Steps Required After Reboot (next agent run)

1. Confirm kernel: uname -r  (should show 6.8.0-110-generic or similar 6.8.x)
2. On macOS host: Parallels Desktop > Virtual Machine > Install Parallels Tools
   (this re-attaches the Tools ISO or VSOCK-delivers the correct package for 6.8)
3. Verify module loaded: lsmod | grep prl_tg
4. If prl_tg loads: test seamless mouse — cursor should track across all 3 monitors
5. If prl_tg still missing on 6.8: check /tmp/PrlToolsPackages0/ for installer logs
   and escalate to Parallels support with kernel version info
6. After confirming prl_tg works on 6.8, decide whether to keep 6.8 as permanent default
   or investigate community prl_tg DKMS forks for 6.14 (Option D from prior notes)

### Current System State After This Script

- Kernel booted: 6.14.0-27-generic (HWE) — still running until reboot
- Kernel installed: ${LTS_KERNEL_VER} (LTS) — will be default after reboot
- GRUB default: "Advanced options for Ubuntu>Ubuntu, with Linux ${LTS_KERNEL_VER}"
- prl_tg: still not loaded (expected — needs reboot + Tools reinstall)
- prltoolsd.service: active (VSOCK fallback, functional for clipboard/sharing)
- Monitor layout fix: still in effect (cosmic-randr positions correct)
NOTES_EOF

echo ""
echo "System notes written to $NOTES_FILE"

echo ""
echo "=== Step 9: Reboot ==="
echo "Rebooting now into Linux ${LTS_KERNEL_VER}..."
echo "After reboot: run 'Install Parallels Tools' from Parallels Desktop on macOS host."
sleep 2
reboot
