#!/usr/bin/env bash
# apply.sh — Apply the Matrix theme to the current user's COSMIC config.
#
# This script copies the theme files under ~/.config/cosmic/, backing up any
# existing ones first. No sudo required — it's a pure userspace operation.
#
# Run as the COSMIC user:
#   bash /home/parallels/Projects/os-setup/configs/cosmic-matrix/apply.sh
#
# After running, log out of COSMIC and log back in (or restart cosmic-panel and
# cosmic-comp) for all changes to take effect.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEST="${XDG_CONFIG_HOME:-$HOME/.config}/cosmic"
BACKUP_DIR="$HOME/.config/cosmic-backups/pre-matrix-$(date +%Y%m%d-%H%M%S)"

echo ">> Matrix theme installer"
echo ">> source: $SCRIPT_DIR"
echo ">> dest:   $DEST"
echo

if [[ ! -d "$DEST" ]]; then
    echo "!! $DEST does not exist — COSMIC may not be installed or has never been started." >&2
    exit 1
fi

# Back up any files we're about to overwrite.
mkdir -p "$BACKUP_DIR"
backed_up=0
while IFS= read -r -d '' src; do
    rel="${src#$SCRIPT_DIR/}"
    # Skip the apply script, README, and wallpaper folder — they are not COSMIC configs
    case "$rel" in
        apply.sh|README.md|wallpaper/*|matrix-wallpaper.*) continue ;;
    esac
    dst="$DEST/$rel"
    if [[ -f "$dst" ]]; then
        mkdir -p "$BACKUP_DIR/$(dirname "$rel")"
        cp -a "$dst" "$BACKUP_DIR/$rel"
        backed_up=$((backed_up + 1))
    fi
done < <(find "$SCRIPT_DIR" -type f -print0)

if [[ $backed_up -gt 0 ]]; then
    echo ">> Backed up $backed_up existing files to: $BACKUP_DIR"
else
    echo ">> No existing files to back up."
    rmdir "$BACKUP_DIR" 2>/dev/null || true
fi

# Now copy the Matrix configs.
copied=0
while IFS= read -r -d '' src; do
    rel="${src#$SCRIPT_DIR/}"
    case "$rel" in
        apply.sh|README.md|wallpaper/*|matrix-wallpaper.*) continue ;;
    esac
    dst="$DEST/$rel"
    mkdir -p "$(dirname "$dst")"
    cp -a "$src" "$dst"
    copied=$((copied + 1))
done < <(find "$SCRIPT_DIR" -type f -print0)
echo ">> Installed $copied config files into $DEST."

# Install the wallpaper PNG if present; generate it first if missing.
PNG="$HOME/.local/share/backgrounds/matrix-rain.png"
if [[ ! -f "$PNG" ]]; then
    if command -v python3 &>/dev/null && python3 -c "import PIL" &>/dev/null; then
        echo ">> Generating matrix-rain.png at 2560x1080 ..."
        python3 "$SCRIPT_DIR/wallpaper/generate-matrix.py" \
            --width 2560 --height 1080 --output "$PNG"
    else
        echo "!! matrix-rain.png not found and Pillow not available — install Pillow then re-run." >&2
        echo "   pip3 install Pillow" >&2
    fi
fi
if [[ -f "$PNG" ]]; then
    echo ">> Wallpaper already at $PNG (COSMIC will pick it up on next login)"
fi

echo
echo ">> Done. To apply:"
echo "   1. Log out of COSMIC and log back in (cleanest)"
echo "   OR"
echo "   2. kill and restart cosmic-panel:  pkill cosmic-panel  (it will respawn)"
echo "      then restart the session via cosmic-settings > Desktop > Appearance (Reset)."
echo
echo ">> To revert:"
echo "   rm -rf \"$DEST\" && cp -a \"$BACKUP_DIR\" \"$DEST\""
