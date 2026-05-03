# Hardware Profile

## Machine
- **Type**: Virtual Machine (Parallels Desktop on Apple Silicon Mac)
- **Architecture**: ARM64 (aarch64)
- **vCPUs**: 6
- **RAM**: 16 GB total (~13 GB available)
- **Storage**: 64 GB virtual SSD (Parallels disk)

## GPU
- **Model**: Virtio 1.0 GPU (Red Hat / Parallels virtual GPU)
- **Driver**: virtio-gpu (kernel built-in)
- **Note**: No discrete GPU — rendering is handled by the Parallels hypervisor

## Display(s)
Three virtual displays (Parallels virtual monitors):
- **Virtual-1**: 2560×1080 @ 59.98 Hz (ultrawide)
- **Virtual-2**: 1728×1084 @ 59.87 Hz
- **Virtual-3**: 1920×1080 @ 59.96 Hz
- **Connector**: Virtual (no physical cable — all via Parallels display server)

## Current Desktop
- **Display Manager**: GDM (GNOME Display Manager) — active
- **Session**: GNOME (on X11 via xrandr)

## Distro
- **OS**: Ubuntu 24.04.4 LTS (Noble Numbat)
- **Kernel**: 6.14.0-27-generic (HWE kernel, arm64)
- **Base**: Debian/Ubuntu
- **Init**: systemd
- **Package manager**: apt / dpkg

## Notes for Agents
- **No NVIDIA/AMD GPU** — avoid proprietary GPU driver advice; virtio-gpu is the only display path
- **ARM64** — some AUR packages or x86-only binaries won't apply; always check arm64 availability
- **Parallels VM** — Wayland compositors may have limited support; X11/XWayland is the safer path for now
- **Multi-monitor** — three virtual displays are already working at native resolutions under X11
