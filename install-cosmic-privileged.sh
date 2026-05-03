#!/usr/bin/env bash
# COSMIC Desktop - Privileged Install Steps
# Run this from a terminal as: sudo bash /home/parallels/Projects/os-setup/install-cosmic-privileged.sh
# OR: bash /home/parallels/Projects/os-setup/install-cosmic-privileged.sh (will prompt for password once)
#
# Source: Pop!_OS noble apt repository (https://apt-origin.pop-os.org/release)
# Architecture: arm64 confirmed available
# Key: 63C46DF0140D738961429F4E204DD8AEC33A7AFF (Pop OS ISO Signing Key)

set -euo pipefail

LOG="/home/parallels/Projects/os-setup/shared/system-notes.md"
POPOS_REPO_URL="https://apt-origin.pop-os.org/release"
POPOS_KEY_FP="63C46DF0140D738961429F4E204DD8AEC33A7AFF"
POPOS_KEY_ID="204DD8AEC33A7AFF"
SOURCES_FILE="/etc/apt/sources.list.d/pop-os-noble.list"
KEYRING_FILE="/etc/apt/trusted.gpg.d/pop-os.gpg"
PREFS_FILE="/etc/apt/preferences.d/pop-os-pin"
WAYLAND_SESSIONS_DIR="/usr/share/wayland-sessions"

log() { echo "[$(date '+%H:%M:%S')] $*"; }
die() { echo "[ERROR] $*" >&2; exit 1; }

# Ensure we're running with sudo/root
if [[ $EUID -ne 0 ]]; then
    exec sudo bash "$0" "$@"
fi

log "=== COSMIC Privileged Install (running as root) ==="
log "Architecture: $(uname -m)"
[[ $(uname -m) == "aarch64" ]] || die "This is for arm64 only"

# --- 1. Install Pop!_OS GPG key ---
log "=== Step 1: Install Pop!_OS apt signing key ==="

# The key was already imported into the user's GPG keyring.
# Export it to the system apt trusted keyring.
if [[ -f /tmp/pop-os-signing-key.gpg ]]; then
    cp /tmp/pop-os-signing-key.gpg "$KEYRING_FILE"
    log "Key installed from /tmp/pop-os-signing-key.gpg to $KEYRING_FILE"
else
    # Fetch key directly via gpg as root
    log "Fetching key from keyserver..."
    gpg --keyserver keyserver.ubuntu.com --recv-keys "$POPOS_KEY_ID" 2>&1 | tail -3
    gpg --export "$POPOS_KEY_FP" > "$KEYRING_FILE"
    log "Key installed to $KEYRING_FILE"
fi

file "$KEYRING_FILE"

# --- 2. Add Pop!_OS noble apt source ---
log "=== Step 2: Add Pop!_OS noble apt source ==="

if [[ -f "$SOURCES_FILE" ]]; then
    log "Source file already exists: $SOURCES_FILE"
    cat "$SOURCES_FILE"
else
    echo "deb [arch=arm64 signed-by=$KEYRING_FILE] $POPOS_REPO_URL noble main" \
        > "$SOURCES_FILE"
    log "Created: $SOURCES_FILE"
    cat "$SOURCES_FILE"
fi

# --- 3. Pin Pop!_OS repo (low priority) so it doesn't override Ubuntu packages ---
log "=== Step 3: Create apt pin preferences ==="

if [[ -f "$PREFS_FILE" ]]; then
    log "Pin file already exists: $PREFS_FILE"
else
    cat > "$PREFS_FILE" <<'PREFS'
# Pop!_OS noble repo — used only for COSMIC packages
# Ubuntu packages have priority 500 by default; give Pop!_OS priority 100
# so Ubuntu packages always win for packages that exist in both repos.
Package: *
Pin: origin apt-origin.pop-os.org
Pin-Priority: 100

# Raise priority for COSMIC-specific packages that only exist in Pop!_OS
Package: cosmic-* pop-de-cosmic pop-fonts xdg-desktop-portal-cosmic
Pin: origin apt-origin.pop-os.org
Pin-Priority: 500
PREFS
    log "Created: $PREFS_FILE"
fi

# --- 4. apt-get update ---
log "=== Step 4: Update apt package index ==="
apt-get update -q 2>&1 | grep -E "^(Get|Hit|Ign|Err|W:|E:)" | head -30 || true
log "apt update complete."

# Quick check: verify COSMIC packages are visible
COSMIC_COUNT=$(apt-cache search "^cosmic-" 2>/dev/null | grep "^cosmic-" | wc -l)
log "COSMIC packages visible in apt: $COSMIC_COUNT"
if [[ $COSMIC_COUNT -eq 0 ]]; then
    die "No COSMIC packages found after adding Pop!_OS repo. Check $SOURCES_FILE and $KEYRING_FILE"
fi

# --- 5. Install COSMIC desktop packages ---
log "=== Step 5: Install COSMIC Desktop ==="
log "This will install cosmic-session and its dependencies..."

# cosmic-session pulls in: cosmic-comp, cosmic-panel, cosmic-applets,
# cosmic-settings, cosmic-settings-daemon, cosmic-bg, cosmic-launcher,
# cosmic-notifications, cosmic-osd, cosmic-idle, cosmic-screenshots,
# xdg-desktop-portal-cosmic, and more.
DEBIAN_FRONTEND=noninteractive apt-get install -y \
    cosmic-session \
    cosmic-term \
    cosmic-edit \
    cosmic-store \
    cosmic-wallpapers \
    cosmic-player \
    cosmic-files

log "Core COSMIC packages installed."

# --- 6. Verify Wayland session file ---
log "=== Step 6: Verify COSMIC Wayland session file ==="

COSMIC_SESSION_FILE="$WAYLAND_SESSIONS_DIR/cosmic.desktop"
mkdir -p "$WAYLAND_SESSIONS_DIR"

if [[ -f "$COSMIC_SESSION_FILE" ]]; then
    log "Session file found: $COSMIC_SESSION_FILE"
    cat "$COSMIC_SESSION_FILE"
else
    log "Session file not installed by package — creating manually..."
    COSMIC_SESSION_BIN=$(command -v cosmic-session 2>/dev/null || echo "/usr/bin/cosmic-session")
    cat > "$COSMIC_SESSION_FILE" <<DESKTOP
[Desktop Entry]
Name=COSMIC
Comment=COSMIC Desktop Environment (System76)
Exec=$COSMIC_SESSION_BIN
TryExec=$COSMIC_SESSION_BIN
Type=Application
DesktopNames=COSMIC
DESKTOP
    log "Created: $COSMIC_SESSION_FILE"
fi

# --- 7. Configure GDM: ensure Wayland is not disabled ---
log "=== Step 7: Configure GDM for Wayland ==="

GDM_CONFIG="/etc/gdm3/custom.conf"

if [[ -f "$GDM_CONFIG" ]]; then
    log "Current GDM config:"
    cat "$GDM_CONFIG"

    if grep -q "^WaylandEnable=false" "$GDM_CONFIG"; then
        sed -i 's/^WaylandEnable=false/WaylandEnable=true/' "$GDM_CONFIG"
        log "Changed WaylandEnable=false to WaylandEnable=true"
    elif grep -q "^#WaylandEnable=false" "$GDM_CONFIG"; then
        log "WaylandEnable=false is commented out — Wayland is already permitted by GDM."
    elif grep -q "WaylandEnable=true" "$GDM_CONFIG"; then
        log "WaylandEnable=true already set — nothing to change."
    else
        # Add WaylandEnable=true under [daemon] section
        sed -i '/^\[daemon\]/a WaylandEnable=true' "$GDM_CONFIG"
        log "Added WaylandEnable=true to [daemon] section."
    fi
else
    mkdir -p "$(dirname "$GDM_CONFIG")"
    cat > "$GDM_CONFIG" <<'GDMCONF'
[daemon]
WaylandEnable=true
GDMCONF
    log "Created GDM config with WaylandEnable=true"
fi

# --- 8. Create Wayland environment profile ---
log "=== Step 8: Create Wayland environment profile ==="

ENV_FILE="/etc/profile.d/cosmic-wayland.sh"
cat > "$ENV_FILE" <<'ENVSCRIPT'
# COSMIC/Wayland environment variables for Parallels VM (virtio-gpu)
# Applied to all login sessions.

if [ -n "$WAYLAND_DISPLAY" ] || [ "$XDG_SESSION_TYPE" = "wayland" ]; then
    # Qt: use Wayland backend
    export QT_QPA_PLATFORM=wayland
    # GTK: use Wayland backend
    export GDK_BACKEND=wayland
    # SDL: use Wayland backend
    export SDL_VIDEODRIVER=wayland
    # Electron/Chromium: use Wayland ozone backend
    export ELECTRON_OZONE_PLATFORM_HINT=wayland
fi

# VA-API: virtio-gpu / virgl driver
export LIBVA_DRIVER_NAME=virtio_gpu
ENVSCRIPT

log "Created: $ENV_FILE"

# --- 9. Final verification ---
log "=== Step 9: Final verification ==="
ERRORS=0

for bin in cosmic-session cosmic-comp cosmic-settings cosmic-panel; do
    if command -v "$bin" &>/dev/null; then
        log "  OK: $bin ($(command -v $bin))"
    else
        log "  MISSING: $bin"
        ERRORS=$((ERRORS + 1))
    fi
done

if [[ -f "$COSMIC_SESSION_FILE" ]]; then
    log "  OK: Session file at $COSMIC_SESSION_FILE"
else
    log "  MISSING: Session file $COSMIC_SESSION_FILE"
    ERRORS=$((ERRORS + 1))
fi

log ""
if [[ $ERRORS -eq 0 ]]; then
    log "=== SUCCESS: COSMIC is installed and ready ==="
else
    log "=== COMPLETED WITH $ERRORS ISSUE(S) — check log above ==="
fi

# --- 10. Write to system-notes.md ---
TIMESTAMP=$(date '+%Y-%m-%d %H:%M')
cat >> "$LOG" <<NOTES

## $TIMESTAMP — COSMIC Desktop Installation

### Result: $([ $ERRORS -eq 0 ] && echo "SUCCESS" || echo "PARTIAL ($ERRORS issues)")

### Installation Method
Pre-built apt packages from Pop!_OS noble repository.
ppa:system76-dev/cosmic does NOT exist — System76 distributes COSMIC
via the Pop!_OS release apt repo (apt-origin.pop-os.org/release).
This repo has native arm64 packages for Ubuntu 24.04 noble.

### Repository Configuration
- apt source:  $SOURCES_FILE
- GPG keyring: $KEYRING_FILE (63C46DF0140D738961429F4E204DD8AEC33A7AFF)
- apt pins:    $PREFS_FILE (priority 100 for non-COSMIC, 500 for COSMIC pkgs)

### Packages Installed via apt
- cosmic-session (meta: pulls cosmic-comp, cosmic-panel, cosmic-applets, etc.)
- cosmic-term, cosmic-edit, cosmic-store, cosmic-wallpapers, cosmic-player, cosmic-files
- xdg-desktop-portal-cosmic (pulled as dep)

### Key Files
- Session: /usr/share/wayland-sessions/cosmic.desktop
- GDM:     /etc/gdm3/custom.conf (WaylandEnable permitted)
- Env:     /etc/profile.d/cosmic-wayland.sh

### Pre-Existing COSMIC User Config
~/.config/cosmic/ already had config files including outputs config
with all 3 virtual monitors correctly pre-configured:
  Virtual-1: 2560x1080@60Hz at (0,0)
  Virtual-2: 1728x1084@60Hz at (2560,0)
  Virtual-3: 1920x1080@60Hz at (4288,0)

### How to Use COSMIC at GDM
1. Log out of GNOME (or: sudo systemctl restart gdm)
2. At the GDM login screen, click your username
3. Click the gear/sprocket icon at the bottom-right
4. Select "COSMIC" from the session list
5. Enter your password and log in

### Wayland Environment
/etc/profile.d/cosmic-wayland.sh sets:
  QT_QPA_PLATFORM=wayland, GDK_BACKEND=wayland (when Wayland session active)
  LIBVA_DRIVER_NAME=virtio_gpu (always, for VA-API with virgl/mesa)

### VM Notes (virtio-gpu / Parallels)
- cosmic-comp is a wlroots-based Wayland compositor — works with virtio-gpu DRM/KMS
- If login fails: journalctl -b -u cosmic-session --no-pager | tail -50
- GNOME session remains default — COSMIC is an additional option at GDM
NOTES

log ""
log "To switch to COSMIC: log out, click gear icon at GDM, select COSMIC."
log "To restart GDM immediately: sudo systemctl restart gdm"
log "(Restarting GDM will drop to login screen — save your work first!)"
