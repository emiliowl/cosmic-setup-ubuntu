# COSMIC Matrix Theme

A portable Matrix-inspired theme for the COSMIC desktop environment.
Aesthetic: sharp corners, transparent panels, phosphor-green on black,
monospace-forward typography, minimal chrome.

## Preview of the Palette

| Role                    | Color      | R,G,B (8-bit)    |
|-------------------------|------------|------------------|
| Accent / bright glyphs  | `#00FF41`  | 0, 255, 65       |
| Mid green (borders)     | `#00CC33`  | 0, 204, 51       |
| Dim green (secondary)   | `#008F11`  | 0, 143, 17       |
| Deep green (background tint) | `#003B00` | 0, 59, 0     |
| Pure black (canvas)     | `#000000`  | 0, 0, 0          |
| Near-black (bg_color)   | `#000700`  | 0, 7, 0          |

## What This Theme Changes

### Sharp Corners
Every `corner_radii` entry is set to `0.0` in the theme builder.
COSMIC normally uses `radius_xl = 160.0` for pill-shaped docks.
The theme overrides this to produce hard rectangles everywhere.

### Transparency
- Top panel: `opacity = 0.55`, background `rgba(0, 0.047, 0, 0.55)` — dark-green tinted glass
- Dock:      `opacity = 0.60`, background `rgba(0, 0.047, 0, 0.60)` — slightly more opaque
- Theme flag `is_frosted = true` — enables the compositor's blur-behind effect
- `cosmic-term`: `opacity = 80` (out of 100) — lets the wallpaper show through the terminal

### Minimalism
- Panel size `XS`, dock size `M` (down from default `L`)
- Panel `padding = 0`, `spacing = 0`, `margin = 0`
- Dock auto-hides after 1000 ms; appears on hover
- Panel applets reduced: dropped Bluetooth (no HW in VM), Tiling, A11y, InputSources
- Dock applets reduced: just launcher + app list (no workspaces button, no minimize)
- Window controls still visible (`show_minimize`, `show_maximize` both true) for usability
- `interface_density = Compact` — tighter widget spacing throughout GTK/libcosmic apps

### Typography
- Interface font: `Noto Sans` Regular — clean, broad Unicode coverage (default COSMIC font)
- Monospace font: `JetBrainsMono Nerd Font` — developer-friendly, ligatures, icon glyphs
- Terminal font: `JetBrainsMono Nerd Font Mono` at 13 pt

### Background
- Solid pure black by default (`com.system76.CosmicBg/v1/backgrounds`)
- Optional: `wallpaper/matrix-rain.svg` — static SVG of falling katakana,
  placed into `~/.local/share/backgrounds/cosmic-matrix/` by the installer.
  Set via `cosmic-settings` > Wallpaper > Add Image.

## File Layout

Each top-level directory matches a COSMIC config namespace. All files
under `v1/` use COSMIC's RON (Rusty Object Notation) format.

```
configs/cosmic-matrix/
├── apply.sh                            # installer/backup script
├── README.md                           # this file
├── wallpaper/
│   └── matrix-rain.svg                 # optional wallpaper
│
├── com.system76.CosmicTheme.Dark.Builder/v1/
│   ├── accent                          # bright Matrix green
│   ├── bg_color                        # near-black with green tint
│   ├── neutral_tint                    # mid green for borders/dividers
│   ├── corner_radii                    # all zero — sharp corners
│   ├── gaps                            # (0, 4) — thin tiling gap
│   ├── active_hint                     # 2 px focus outline
│   └── is_frosted                      # true — compositor blur
│
├── com.system76.CosmicPanel.Panel/v1/  # top bar: transparent, minimal
├── com.system76.CosmicPanel.Dock/v1/   # bottom dock: sharp, autohide
├── com.system76.CosmicTk/v1/           # toolkit: fonts, density
├── com.system76.CosmicTerm/v1/         # terminal: opacity, fonts
└── com.system76.CosmicBg/v1/           # wallpaper: solid black
```

## Install

```bash
bash /home/parallels/Projects/os-setup/configs/cosmic-matrix/apply.sh
```

The script:
1. Backs up any files it will overwrite to
   `~/.config/cosmic-backups/pre-matrix-<timestamp>/`
2. Copies all config files into `~/.config/cosmic/`
3. Copies the SVG wallpaper to `~/.local/share/backgrounds/cosmic-matrix/`

After running, log out of COSMIC and log back in for all changes to apply.
Live-reload works for theme and font changes, but panel layout and opacity
settings need a fresh session.

## Revert

The installer prints the exact revert command at the end. It looks like:

```bash
rm -rf ~/.config/cosmic && cp -a ~/.config/cosmic-backups/pre-matrix-<timestamp> ~/.config/cosmic
```

Or selectively restore one namespace:

```bash
rm -rf ~/.config/cosmic/com.system76.CosmicTheme.Dark.Builder
cp -a ~/.config/cosmic-backups/pre-matrix-<ts>/com.system76.CosmicTheme.Dark.Builder ~/.config/cosmic/
```

## Reusing on Another Machine

This directory is entirely portable. To apply on any COSMIC install:

```bash
git clone <this repo> ~/projects/os-setup
bash ~/projects/os-setup/configs/cosmic-matrix/apply.sh
```

Prerequisites:
- COSMIC DE ≥ 1.0 (uses the `v1/` config schema)
- `fonts-jetbrains-mono` or JetBrainsMono Nerd Font installed under
  `~/.local/share/fonts/` (ships with most Nerd Font bundles)
- `fonts-noto` for the interface font

Missing fonts fall back to the system default monospace/sans, without error.

## Design Notes

### Why theme the *Builder*, not the baked Dark theme?
COSMIC computes the full `com.system76.CosmicTheme.Dark` palette (base, hover,
pressed, selected, focus, divider, on, small_widget) from the small
`.Builder` inputs via `cosmic-theme`. Writing only the Builder keeps the
theme authorable — `cosmic-settings > Appearance` can still tweak further
without overwriting a deep color tree. The daemon regenerates the full
theme on every Builder change.

### Why opacity 0.55 / 0.60 (not lower)?
Below ~0.45 the panel text becomes hard to read over busy wallpapers.
At 0.55 the green tint is visible, the wallpaper bleeds through, and
applet icons remain legible. Adjust `opacity` in each panel's config
if you prefer more or less see-through.

### Why is_frosted = true?
`is_frosted` tells cosmic-comp to composite panel backgrounds with a
blur effect. On virtio-gpu (in a VM) this is GPU-accelerated via virgl
and is cheap enough for the top panel + dock. On older hardware or when
blur causes artifacts, set `is_frosted = false` and the panels will
just use flat semi-transparent green.

### Why not make the Dock a pill again?
A rounded dock contradicts the Matrix aesthetic's CRT-terminal origin.
Sharp rectangles read as "pure terminal buffer" — the same visual
language as `cosmic-term` with a solid border. Floating pill docks are
an iOS/macOS convention; grid-aligned rectangles are more Unix.
