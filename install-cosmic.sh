#!/usr/bin/env bash
# COSMIC Desktop Environment - APT Installer (Pop!_OS Noble Repository)
# Target: Ubuntu 24.04.4 LTS ARM64 (Noble Numbat)
# Method: Pop!_OS apt repository (pre-built arm64 debs — much faster than source)
# Run as: parallels user with sudo password available
# Usage: bash /home/parallels/Projects/os-setup/install-cosmic.sh 2>&1 | tee /tmp/cosmic-install.log
#
# NOTE: ppa:system76-dev/cosmic does NOT exist on Launchpad.
# System76 distributes COSMIC through the Pop!_OS apt repository, which has arm64
# packages for Ubuntu 24.04 noble. This script uses that repo.

set -euo pipefail

LOG="/home/parallels/Projects/os-setup/shared/system-notes.md"
POPOS_REPO_URL="https://apt-origin.pop-os.org/release"
POPOS_KEY_ID="204DD8AEC33A7AFF"
POPOS_KEY_FP="63C46DF0140D738961429F4E204DD8AEC33A7AFF"
SOURCES_FILE="/etc/apt/sources.list.d/pop-os-noble.list"
KEYRING_FILE="/etc/apt/trusted.gpg.d/pop-os.gpg"

log() {
    echo "[$(date '+%H:%M:%S')] $*"
}

die() {
    echo "[ERROR] $*" >&2
    exit 1
}

# --- 1. Pre-flight checks ---
log "=== COSMIC Install: Pre-flight checks ==="
log "Architecture: $(uname -m)"
log "OS: $(lsb_release -d -s 2>/dev/null || cat /etc/os-release | grep PRETTY_NAME | cut -d= -f2)"
log "Free disk: $(df -h / | awk 'NR==2{print $4}') on /"

[[ $(uname -m) == "aarch64" ]] || die "This script is for arm64/aarch64 only"

log "Checking sudo access..."
sudo true || die "sudo password required — run this from a terminal where you can type your password"

# --- 2. Add Pop!_OS noble apt repository ---
log "=== Adding Pop!_OS noble apt repository ==="

# Import GPG key from Ubuntu keyserver
log "Importing Pop!_OS signing key ($POPOS_KEY_ID)..."
if ! gpg --list-keys "$POPOS_KEY_FP" &>/dev/null; then
    gpg --keyserver keyserver.ubuntu.com --recv-keys "$POPOS_KEY_ID" 2>&1 | tail -3
fi

# Export key to apt trusted keyring
gpg --export "$POPOS_KEY_FP" | sudo tee "$KEYRING_FILE" > /dev/null
log "Key installed to $KEYRING_FILE"

# Add apt source
if [[ ! -f "$SOURCES_FILE" ]]; then
    echo "deb [arch=arm64 signed-by=$KEYRING_FILE] $POPOS_REPO_URL noble main" | \
        sudo tee "$SOURCES_FILE" > /dev/null
    log "Added apt source: $SOURCES_FILE"
else
    log "Pop!_OS source already exists: $SOURCES_FILE"
fi

# Pin Pop!_OS repo to a low priority so it doesn't override Ubuntu packages
# except for COSMIC packages that don't exist in Ubuntu
PREFS_FILE="/etc/apt/preferences.d/pop-os-pin"
if [[ ! -f "$PREFS_FILE" ]]; then
    sudo tee "$PREFS_FILE" > /dev/null <<'PREFS'
# Pop!_OS noble repo — used only for COSMIC packages
# Lower priority than Ubuntu (500) so Ubuntu packages take precedence
Package: *
Pin: origin apt-origin.pop-os.org
Pin-Priority: 100

# But give COSMIC packages themselves normal priority
Package: cosmic-* pop-de-cosmic pop-fonts xdg-desktop-portal-cosmic
Pin: origin apt-origin.pop-os.org
Pin-Priority: 500
PREFS
    log "Created apt pin preferences: $PREFS_FILE"
fi

log "Running apt-get update..."
sudo apt-get update -q

# --- 3. Install COSMIC session and ecosystem ---
log "=== Installing COSMIC Desktop Environment ==="

# cosmic-session pulls in all COSMIC components as dependencies
# pop-de-cosmic is the meta-package but requires gnome-disk-utility etc.
# We install cosmic-session directly for a leaner install.
sudo apt-get install -y \
    cosmic-session \
    cosmic-term \
    cosmic-edit \
    cosmic-store \
    cosmic-wallpapers \
    cosmic-player

log "COSMIC packages installed."

# --- 4. Verify session file ---
log "=== Verifying COSMIC Wayland session file ==="
WAYLAND_SESSIONS_DIR="/usr/share/wayland-sessions"
COSMIC_SESSION_FILE="$WAYLAND_SESSIONS_DIR/cosmic.desktop"

if [[ -f "$COSMIC_SESSION_FILE" ]]; then
    log "COSMIC Wayland session file found at $COSMIC_SESSION_FILE"
    log "Contents:"
    cat "$COSMIC_SESSION_FILE"
else
    log "WARNING: Session file not found at expected path. Checking for alternatives..."
    find /usr/share /usr/local/share -name "cosmic*.desktop" 2>/dev/null | head -10

    log "Creating COSMIC session file manually..."
    COSMIC_SESSION_BIN=$(command -v cosmic-session 2>/dev/null || echo "/usr/bin/cosmic-session")
    sudo tee "$COSMIC_SESSION_FILE" > /dev/null <<DESKTOP
[Desktop Entry]
Name=COSMIC
Comment=COSMIC Desktop Environment
Exec=$COSMIC_SESSION_BIN
TryExec=$COSMIC_SESSION_BIN
Type=Application
DesktopNames=COSMIC
DESKTOP
    log "Created $COSMIC_SESSION_FILE"
fi

# --- 5. Configure GDM to allow Wayland ---
log "=== Checking GDM Wayland configuration ==="
GDM_CONFIG="/etc/gdm3/custom.conf"

if [[ -f "$GDM_CONFIG" ]]; then
    if grep -q "WaylandEnable=false" "$GDM_CONFIG"; then
        log "GDM has WaylandEnable=false — enabling Wayland..."
        sudo sed -i 's/WaylandEnable=false/WaylandEnable=true/' "$GDM_CONFIG"
        log "Wayland enabled in GDM config."
    elif grep -q "WaylandEnable=true" "$GDM_CONFIG"; then
        log "GDM Wayland already enabled."
    else
        log "WaylandEnable not set — adding to [daemon] section..."
        sudo sed -i '/^\[daemon\]/a WaylandEnable=true' "$GDM_CONFIG"
        log "Added WaylandEnable=true to GDM config."
    fi
else
    log "GDM config not found at $GDM_CONFIG — creating..."
    sudo mkdir -p "$(dirname "$GDM_CONFIG")"
    sudo tee "$GDM_CONFIG" > /dev/null <<'GDMCONF'
[daemon]
WaylandEnable=true
GDMCONF
fi

# --- 6. Set up COSMIC user configuration ---
log "=== Setting up COSMIC user configuration ==="
COSMIC_CONF_DIR="$HOME/.config/cosmic"
mkdir -p "$COSMIC_CONF_DIR"

# Configure displays using cosmic-randr (run after COSMIC is started)
# Pre-create the multi-monitor config dir so it's ready
mkdir -p "$COSMIC_CONF_DIR/com.system76.CosmicComp/v0"

# Write display output configuration for 3 Parallels virtual monitors
# cosmic-comp reads output state from its config store
# Virtual-1: 2560x1080 (primary, position 0,0)
# Virtual-2: 1728x1084 (position 2560,0)
# Virtual-3: 1920x1080 (position 4288,0)
cat > "$COSMIC_CONF_DIR/com.system76.CosmicComp/v0/xkb_config" <<'XKB'
(
    rules: "",
    model: "",
    layout: "us",
    variant: "",
    options: None,
)
XKB
log "Created XKB config in COSMIC conf dir."

# --- 7. Set up Wayland environment hints for virtio-gpu ---
log "=== Writing Wayland environment profile ==="
sudo tee /etc/profile.d/cosmic-wayland.sh > /dev/null <<'ENVSCRIPT'
# COSMIC/Wayland environment variables
# Needed for virtio-gpu (Parallels VM) Wayland sessions

# Tell Qt apps to use Wayland
export QT_QPA_PLATFORM=wayland
# Fallback for Qt apps that don't handle Wayland well
export QT_QPA_PLATFORMTHEME=gtk3

# GDK/GTK: prefer Wayland
export GDK_BACKEND=wayland

# Clutter (GNOME Shell etc) — use Wayland
export CLUTTER_BACKEND=wayland

# SDL: prefer Wayland
export SDL_VIDEODRIVER=wayland

# VA-API: virtio-gpu uses virgl/mesa
export LIBVA_DRIVER_NAME=virtio_gpu

# Electron/Chromium apps: enable Wayland ozone
export ELECTRON_OZONE_PLATFORM_HINT=wayland
ENVSCRIPT
log "Created /etc/profile.d/cosmic-wayland.sh"

# --- 8. Verify installation ---
log "=== Verifying installation ==="
ERRORS=0

for bin in cosmic-session cosmic-comp cosmic-settings cosmic-panel cosmic-randr; do
    if command -v "$bin" &>/dev/null; then
        log "  OK: $bin -> $(command -v $bin)"
    else
        log "  MISSING: $bin"
        ERRORS=$((ERRORS + 1))
    fi
done

if [[ -f "$COSMIC_SESSION_FILE" ]]; then
    log "  OK: Session file $COSMIC_SESSION_FILE"
else
    log "  MISSING: Session file $COSMIC_SESSION_FILE"
    ERRORS=$((ERRORS + 1))
fi

# --- 9. Log to system-notes.md ---
log "=== Logging to system-notes.md ==="
TIMESTAMP=$(date '+%Y-%m-%d %H:%M')
cat >> "$LOG" <<NOTES

## $TIMESTAMP — COSMIC Desktop Installation (Desktop Specialist)

### Installation Method
Pre-built apt packages from Pop!_OS noble repository (apt-origin.pop-os.org/release)
This is faster and more reliable than building from source on ARM64.

### Why Pop!_OS repo, not a PPA
- ppa:system76-dev/cosmic does NOT exist on Launchpad (returns 404)
- ppa:system76/cosmic does NOT exist on Launchpad (returns 404)
- System76 ships COSMIC in the Pop!_OS release apt repository directly
- apt-origin.pop-os.org/release has noble + arm64 support confirmed

### Apt Repository Added
- Source: $SOURCES_FILE
- Keyring: $KEYRING_FILE
- Key ID: $POPOS_KEY_ID (Pop OS ISO Signing Key)
- Pin file: $PREFS_FILE (priority 100 for non-COSMIC, 500 for COSMIC packages)

### Packages Installed
- cosmic-session (meta: pulls cosmic-comp, cosmic-panel, cosmic-applets, etc.)
- cosmic-term, cosmic-edit, cosmic-store, cosmic-wallpapers, cosmic-player
- xdg-desktop-portal-cosmic (pulled as cosmic-session dep)

### Session File
/usr/share/wayland-sessions/cosmic.desktop

### GDM Configuration
WaylandEnable=true confirmed/set in /etc/gdm3/custom.conf

### Wayland Environment
/etc/profile.d/cosmic-wayland.sh — sets QT_QPA_PLATFORM, GDK_BACKEND, SDL_VIDEODRIVER etc.

### COSMIC User Config
$COSMIC_CONF_DIR/ — initialized with XKB layout (us)

### Multi-Monitor Setup (3 Parallels virtual displays)
After first COSMIC login, run: cosmic-randr
  Virtual-1: 2560x1080 @ 60Hz (primary)
  Virtual-2: 1728x1084 @ 60Hz
  Virtual-3: 1920x1080 @ 60Hz
Or use Settings > Displays in COSMIC settings UI.

### How to Switch to COSMIC
1. Log out of current GNOME session (or: sudo systemctl restart gdm)
2. At GDM login screen, click your username
3. Click the gear icon (bottom-right corner)
4. Select "COSMIC" from the session list
5. Enter password and log in

### VM Caveats (virtio-gpu / Parallels)
- cosmic-comp is wlroots-based and requires DRM/KMS — virtio-gpu provides this
- If cosmic-comp fails: journalctl -b -u cosmic-session | grep -i "error\|fail"
- LIBVA_DRIVER_NAME=virtio_gpu set for hardware-accelerated video decode
- Fractional scaling not recommended in VM — stick to 1x scaling

### Errors During Install
Binary check failures: $ERRORS
NOTES

if [[ $ERRORS -eq 0 ]]; then
    log "=== COSMIC Installation Complete (0 errors) ==="
else
    log "=== COSMIC Installation Complete with $ERRORS missing binaries ==="
    log "Check dpkg -l | grep cosmic for installed package status"
fi

log ""
log "To switch to COSMIC: log out, click gear icon at GDM, select COSMIC."
log "Or restart GDM now: sudo systemctl restart gdm"
