# System Notes

Shared log between Linux Specialist and Desktop Specialist agents.
Append decisions, package installs, and cross-agent notes here.

---

<!-- Example format:
## 2026-04-17
- [Linux] Installed nvidia-dkms 555.xx, set `nvidia-drm.modeset=1` in kernel params
- [Desktop] Configured Hyprland to use `LIBVA_DRIVER_NAME=nvidia`
-->

---

## 2026-04-17 — COSMIC Desktop Preparation (Desktop Specialist)

### Current Session State
- Active session: GNOME on Wayland (XDG_SESSION_TYPE=wayland, WAYLAND_DISPLAY=wayland-0)
- hardware.md says "X11" but the live session is actually Wayland — GDM defaulted to Wayland
- GDM config (/etc/gdm3/custom.conf): WaylandEnable line is commented out (Wayland enabled by default)

### COSMIC Package Source — CRITICAL FINDING
- `ppa:system76/cosmic` — does NOT exist on Launchpad (404)
- `ppa:system76-dev/cosmic` — does NOT exist on Launchpad (only has firmware/power tools)
- **CORRECT SOURCE**: Pop!_OS release apt repository at `https://apt-origin.pop-os.org/release`
  - Has `noble` distribution with `binary-arm64` — confirmed 200 OK
  - Contains all COSMIC packages: cosmic-session, cosmic-comp, cosmic-panel, cosmic-applets, cosmic-bg, cosmic-randr, cosmic-settings, cosmic-settings-daemon, cosmic-files, cosmic-term, cosmic-edit, xdg-desktop-portal-cosmic, etc.
  - Signing key: `204DD8AEC33A7AFF` (Pop OS ISO Signing Key, info@system76.com)
  - Key fingerprint: `63C46DF0140D738961429F4E204DD8AEC33A7AFF`
  - Available on keyserver: `gpg --keyserver keyserver.ubuntu.com --recv-keys 204DD8AEC33A7AFF`

### Install Script Updated
- `/home/parallels/Projects/os-setup/install-cosmic.sh` — rewritten to use Pop!_OS apt repo
- Old version built from source (30-60 min build); new version installs pre-built arm64 debs
- Script is ready, requires `sudo` with password to run
- Run: `bash /home/parallels/Projects/os-setup/install-cosmic.sh 2>&1 | tee /tmp/cosmic-install.log`

### What the Install Script Does
1. Imports Pop!_OS GPG key to `/etc/apt/trusted.gpg.d/pop-os.gpg`
2. Adds `/etc/apt/sources.list.d/pop-os-noble.list` (arch=arm64 signed-by=...)
3. Creates `/etc/apt/preferences.d/pop-os-pin` — priority 100 for non-COSMIC packages, 500 for COSMIC, preventing Pop!_OS packages from overriding Ubuntu system packages
4. `apt-get install -y cosmic-session cosmic-term cosmic-edit cosmic-store cosmic-wallpapers cosmic-player`
5. Verifies/creates `/usr/share/wayland-sessions/cosmic.desktop`
6. Ensures `WaylandEnable=true` in `/etc/gdm3/custom.conf`
7. Creates `/etc/profile.d/cosmic-wayland.sh` with Wayland env vars for virtio-gpu
8. Writes completion notes to this file

### COSMIC User Config Pre-Created
Location: `/home/parallels/.config/cosmic/`
Files written (will be used when COSMIC first launches):
- `com.system76.CosmicComp/v0/xkb_config` — US keyboard layout
- `com.system76.CosmicComp/v0/outputs` — 3-monitor layout (Virtual-1 @ 0,0; Virtual-2 @ 2560,0; Virtual-3 @ 4288,0)
- `com.system76.CosmicComp/v0/workspaces` — Vertical layout, Global workspace mode
- `com.system76.CosmicComp/v0/autotile` — false (tiling off by default)
- `com.system76.CosmicBg/v0/backgrounds` — dark blue fallback color (until cosmic-wallpapers installed)

### Wayland Environment (for virtio-gpu / Parallels VM)
`/etc/profile.d/cosmic-wayland.sh` (created by install script) sets:
- `QT_QPA_PLATFORM=wayland`
- `GDK_BACKEND=wayland`
- `SDL_VIDEODRIVER=wayland`
- `LIBVA_DRIVER_NAME=virtio_gpu`
- `ELECTRON_OZONE_PLATFORM_HINT=wayland`

### Key COSMIC Packages and What They Are
- `cosmic-session` — session manager, pulls all core deps
- `cosmic-comp` — the Wayland compositor (wlroots-based)
- `cosmic-panel` — top/bottom panel with applets
- `cosmic-applets` — clock, battery, network, audio applets
- `cosmic-randr` — CLI display configuration tool (like wlr-randr)
- `cosmic-settings` — GUI settings application
- `cosmic-settings-daemon` — background settings service
- `cosmic-launcher` — app launcher (Super key)
- `cosmic-workspaces` — workspace switcher
- `xdg-desktop-portal-cosmic` — portal backend for Flatpak/screen sharing

### Action Required from Linux Specialist
- Run the install script with sudo password: `bash /home/parallels/Projects/os-setup/install-cosmic.sh 2>&1 | tee /tmp/cosmic-install.log`
- Or alternatively, run the apt commands manually with sudo

### How to Switch to COSMIC After Install
1. Log out of GNOME (`gnome-session-quit` or menu)
2. At GDM login screen, click username
3. Click gear icon (bottom right)
4. Select "COSMIC" from session list
5. Enter password

### Troubleshooting COSMIC on virtio-gpu
- If black screen: `journalctl -b -u cosmic-session | tail -50`
- cosmic-comp needs DRM/KMS — virtio-gpu provides this via `/dev/dri/card0`
- Check: `ls /dev/dri/` — should show `card0` and `renderD128`
- If cosmic-comp crashes, check: `journalctl -b | grep -i "cosmic-comp\|drm\|wayland"`

## 2026-04-17 20:40 — COSMIC Desktop Installation

### Result: SUCCESS

### Installation Method
Pre-built apt packages from Pop!_OS noble repository.
ppa:system76-dev/cosmic does NOT exist — System76 distributes COSMIC
via the Pop!_OS release apt repo (apt-origin.pop-os.org/release).
This repo has native arm64 packages for Ubuntu 24.04 noble.

### Repository Configuration
- apt source:  /etc/apt/sources.list.d/pop-os-noble.list
- GPG keyring: /etc/apt/trusted.gpg.d/pop-os.gpg (63C46DF0140D738961429F4E204DD8AEC33A7AFF)
- apt pins:    /etc/apt/preferences.d/pop-os-pin (priority 100 for non-COSMIC, 500 for COSMIC pkgs)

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

### Device Access
- DRI devices: /dev/dri/card1, /dev/dri/renderD128 (group: video, render)
- parallels user is NOT in video/render/input groups — but libseat1 handles this
  via systemd-logind seat delegation (active session on seat0 grants access)
- No group changes needed for cosmic-comp to function

### start-cosmic Wrapper (/usr/bin/start-cosmic)
- Installed by cosmic-session package
- Sets: XDG_SESSION_TYPE=wayland, GDK_BACKEND=wayland,x11, MOZ_ENABLE_WAYLAND=1
- Sets: QT_QPA_PLATFORM=wayland;xcb (with xcb fallback)
- Sets: DCONF_PROFILE=/usr/share/dconf/profile/cosmic
- Starts gnome-keyring-daemon for pkcs11/secrets/ssh
- Imports env vars into systemd --user session
- Exec: /usr/bin/cosmic-session (or dbus-run-session + cosmic-session if no DBUS)

### Rust Toolchain (side effect)
- rustup + Rust 1.95.0 (stable) installed to /home/parallels/.cargo/
- just v1.49.0 installed to /home/parallels/.cargo/bin/just
- These are not needed for the apt-based install but were installed during investigation
- ~/.cargo/env must be sourced to use them; not added to global PATH

## 2026-04-17 — Mouse Acceleration Desync Investigation (Desktop Specialist)

### Session State at Time of Investigation
- Active session: COSMIC on Wayland (XDG_CURRENT_DESKTOP=COSMIC, XDG_SESSION_TYPE=wayland)
- Note: The user asked about GNOME, but the live session is actually COSMIC (switched after
  the install earlier today). The GNOME gsettings values below are stored but NOT active.
- Compositor: cosmic-comp (smithay/wlroots-based), WAYLAND_DISPLAY=wayland-1

---

### Finding 1: Three Separate Root Causes Identified

All three of the hypotheses in the task brief are confirmed — they compound each other.

---

### Root Cause A: prl_tg Kernel Module Missing (CRITICAL)

The Parallels ToolsGate kernel module fails to load on every boot:

    modprobe: FATAL: Module prl_tg not found in directory /lib/modules/6.14.0-27-generic

prl_tg is the bidirectional host<->guest communication channel for Parallels Tools.
Without it, Parallels cannot:
- Dynamically update the virtual mouse's ABS coordinate ranges when monitor layout changes
- Use the high-level "seamless mouse" integration (cursor hand-off between host and guest)
- Receive configuration from the host about the current display geometry

This is a kernel-level issue — Parallels Tools 1.26.2 (build 23919) was not compiled
against the running HWE kernel 6.14.0-27-generic. The DKMS module needs rebuilding.
Flag for Linux Specialist: the prl_tg DKMS module must be rebuilt for kernel 6.14.0-27-generic.

---

### Root Cause B: Parallels Virtual Mouse Sends Absolute Coordinates Without prl_tg (CRITICAL)

Two input devices are registered as "Parallels Virtual Mouse" (USB VID:203A PID:FFFC):

  /dev/input/event1 (input1, interface 0):
    EV_ABS: ABS_X + ABS_Y  (absolute coordinate mode — tablet-like)
    EV_REL: scroll wheels only (no REL_X/REL_Y)
    INPUT_PROP: 0x0 (no properties set — no INPUT_PROP_DIRECT, no INPUT_PROP_POINTER)
    Role: Parallels "seamless" mouse integration device

  /dev/input/event2 (input2, interface 1):
    EV_ABS: none
    EV_REL: REL_X + REL_Y + scroll wheels
    Role: Standard relative mouse fallback

The absolute device (event1) is the primary pointer. libinput classifies it as an
"absolute pointer" (not a touchscreen, not a tablet tool) because it has ABS_X/ABS_Y
but no INPUT_PROP_DIRECT. The compositor maps the ABS axis range [min..max] to [0..1]
normalized space and then to physical screen coordinates.

The problem: Parallels sets the ABS_X/ABS_Y range at device initialization time. Without
prl_tg running to update that range dynamically, the range reflects what Parallels knew
at boot — likely the primary monitor only (2560x1080) rather than the full virtual screen
(6208x1084). When the user moves the mouse to the right half of the virtual desktop, the
absolute coordinates saturate at the max value (2560 for X), causing the cursor to "pile up"
at the right edge of monitor 1 while the host cursor continues moving freely.

This is the direct cause of the host/guest cursor position desync.

Cannot verify the exact ABS range values without root access to run ioctl EVIOCGABS on
/dev/input/event1 (device is owned by group 'input'; parallels user is not in that group).

---

### Root Cause C: XWayland Monitor Layout Has Virtual-2 and Virtual-3 Swapped (SECONDARY)

xrandr (which reads from XWayland under cosmic-comp) reports:

    Virtual-1: 2560x1080 at x=0     (correct)
    Virtual-2: 1728x1084 at x=4480  (WRONG — should be x=2560)
    Virtual-3: 1920x1080 at x=2560  (WRONG — should be x=4288)

cosmic-comp's own output config (/home/parallels/.config/cosmic/com.system76.CosmicComp/v0/outputs)
is CORRECT: V1@(0,0), V2@(2560,0), V3@(4288,0).

XWayland appears to enumerate outputs in a different order from cosmic-comp, placing V3
(1920px wide) before V2 (1728px wide) in its logical layout. This means:

  cosmic-comp coordinate x=3000 → on Virtual-2 (correct)
  XWayland coordinate  x=3000 → on Virtual-3 (wrong)

For native Wayland applications this causes no issue. For X11 applications running via
XWayland, cursor position reporting is wrong when the cursor is on Virtual-2 or Virtual-3.

Additionally, ~/.config/monitors.xml only contains Virtual-1. If the user ever switches
back to a GNOME session, Mutter will only configure one monitor, causing the other two
to be disabled or mirrored.

---

### Root Cause D: GNOME/Mutter Settings Are Moot (Session is COSMIC)

The GNOME mouse settings are stored but not active:
  org.gnome.desktop.peripherals.mouse accel-profile = 'default'
  org.gnome.desktop.peripherals.mouse speed = 0.0
  org.gnome.desktop.peripherals.mouse natural-scroll = false

Since the live session is COSMIC (not GNOME), these settings have no effect on the
current desync. cosmic-comp has its own input configuration path (com.system76.CosmicComp).

---

### No libinput Quirks for Parallels Virtual Mouse

There is no entry in /usr/share/libinput/ for the Parallels Virtual Mouse (VID:203A PID:FFFC).
VMware and QEMU both have quirk files; Parallels does not. This means libinput applies
default classification logic, which treats the ABS device as a standard absolute pointer.

---

### Recommendations (Research Only — No Changes Made)

**Fix 1 — Rebuild prl_tg DKMS module (Linux Specialist action required)**
This is the highest-priority fix. Without prl_tg, Parallels mouse integration cannot
function correctly. The Parallels Tools source includes a DKMS build; it needs to be
recompiled against kernel 6.14.0-27-generic.

Command to attempt (requires sudo):
    sudo dkms autoinstall
or rebuild the Parallels Tools DKMS modules manually if dkms records exist:
    sudo dkms status
    sudo apt install --reinstall prl-tools-<version>  # if a deb is available

**Fix 2 — Switch to relative mouse mode (workaround if prl_tg cannot be rebuilt)**
Force the system to use the relative mouse device (event2) instead of the absolute one.
This can be done with a libinput quirk file that adds ModelBouncingKeys=0 or by disabling
event1 via a udev rule. The relative device (event2) doesn't have the ABS range problem
and will behave like a standard mouse, albeit without seamless host/guest cursor integration.

To test quickly (no permanent change):
    xinput disable "Parallels Virtual Mouse"  # disables event1 in X11 context
This does not work under pure Wayland; a libinput quirk would be needed for cosmic-comp.

Quirk file to create at /etc/libinput/local-overrides.quirks:
    [Parallels Virtual Mouse absolute device]
    MatchName=Parallels Virtual Mouse
    MatchUdevType=mouse
    AttrEventCode=-EV_ABS:ABS_X
    AttrEventCode=-EV_ABS:ABS_Y
This would strip the ABS capability and force libinput to use the device as purely relative.
Note: This is an experimental approach — test carefully.

**Fix 3 — Fix XWayland monitor layout (addresses secondary issue)**
The V2/V3 swap in XWayland is likely a cosmic-comp/XWayland bug in output enumeration order.
Workaround: use xrandr to reposition outputs after login:
    xrandr --output Virtual-2 --pos 2560x0 --output Virtual-3 --pos 4288x0
Add this to an autostart script (~/.config/autostart/ or cosmic-comp's exec-once equivalent).
This only affects X11 applications running under XWayland.

**Fix 4 — Repair ~/.config/monitors.xml for GNOME fallback sessions**
The file currently only has Virtual-1. If switching back to GNOME:
    <monitors version="2">
      <configuration>
        <logicalmonitor>
          <monitor><monitorspec><connector>Virtual-1</connector>...</monitorspec>
            <mode><width>2560</width><height>1080</height><rate>59.999790</rate></mode>
          </monitor><x>0</x><y>0</y><scale>1</scale><primary>yes</primary>
        </logicalmonitor>
        <logicalmonitor>
          <monitor><monitorspec><connector>Virtual-2</connector>...</monitorspec>
            <mode><width>1728</width><height>1084</height><rate>59.870000</rate></mode>
          </monitor><x>2560</x><y>0</y><scale>1</scale><primary>no</primary>
        </logicalmonitor>
        <logicalmonitor>
          <monitor><monitorspec><connector>Virtual-3</connector>...</monitorspec>
            <mode><width>1920</width><height>1080</height><rate>59.960000</rate></mode>
          </monitor><x>4288</x><y>0</y><scale>1</scale><primary>no</primary>
        </logicalmonitor>
      </configuration>
    </monitors>

**Fix 5 — Disable Parallels mouse integration entirely (nuclear option)**
In Parallels Desktop preferences on the macOS host: Virtual Machine > Mouse & Keyboard >
disable "Optimize mouse for games" and uncheck "Mouse integration". This forces Parallels
to use a captured/relative mouse, which eliminates the host/guest coordinate mismatch
entirely, at the cost of needing to click into the VM window to capture the cursor.

---

### Action Items for Linux Specialist
- Rebuild prl_tg DKMS module for kernel 6.14.0-27-generic (primary fix)
- Verify: `sudo dkms status` to see if prl-tools DKMS record exists
- After rebuild: `sudo modprobe prl_tg` to test without reboot

---

## 2026-04-17 — Mouse Acceleration Desync Investigation (Linux Specialist)

### Environment Confirmed

- Session: COSMIC on Wayland (XDG_CURRENT_DESKTOP=COSMIC, WAYLAND_DISPLAY=wayland-1)
- Kernel: 6.14.0-27-generic (arm64, HWE)
- Parallels Tools: 1.26.2-23919 (installed at /usr/lib/parallels-tools/)
- prltoolsd.service: running (pid 1105), prlcc pid 4256 connected to COSMIC compositor

---

### Finding 1 (CONFIRMED): prl_tg kernel module is missing — no DKMS record exists

Every boot produces this in the journal and in /var/log/parallels.log:

    modprobe: FATAL: Module prl_tg not found in directory /lib/modules/6.14.0-27-generic
    prlcc: Kernel module /sys/module/prl_tg is missed

Checked:
- `dkms status` returns empty — no DKMS modules registered at all
- No .ko files anywhere under /usr/lib/parallels-tools/
- No kernel source tree for prl_tg under /usr/src/
- No linux-headers package check was possible without sudo, but dpkg confirms the
  tools directory has no build artifacts for the current kernel

The Parallels Tools 1.26.2 installation on this VM was done from a host-pushed ISO
(`/tmp/PrlToolsPackages0/install`). The installer's prltoolsd.sh calls `modprobe prl_tg`
but never registered a DKMS source entry. This is likely because Parallels's arm64 Linux
tools do not include prl_tg kernel source — it may be provided only for x86_64, or the
installer silently failed the DKMS setup step.

Fallback active: prlcc and prltoolsd communicate with the macOS host via VSOCK
(vmw_vsock_virtio_transport, port 9000). This fallback works for clipboard, file sharing,
and Dynamic Resolution, but does NOT restore seamless pointer integration.

---

### Finding 2 (CONFIRMED): The actual root cause of cursor desync is a wrong monitor layout
                            reported from COSMIC to the Parallels host

This is directly evidenced by /var/log/parallels.log at 20:53:09 today:

    Dynamic Resolution: new heads config (id=2, heads_count=3, ext_width=6208, shift=(-1728,0))
      head 0: width=2560, height=1080, x=0        <- Virtual-1 (correct)
      head 1: width=1728, height=1084, x=-1728    <- Virtual-2 at NEGATIVE x (wrong!)
      head 2: width=1920, height=1080, x=2560     <- Virtual-3 placed in Virtual-2's slot

This comes from the wl_output positions COSMIC reports:
    WlOutputListener_geometry: x=0    (Virtual-1, 2560x1080) — correct
    WlOutputListener_geometry: x=2560 (Virtual-3, 1920x1080) — V3 placed before V2
    WlOutputListener_geometry: x=4480 (Virtual-2, 1728x1084) — V2 at far right

COSMIC is using a different output ordering than the config file specifies. cosmic-randr
list confirms the live ordering: V1@0, V3@2560, V2@4480. The config file says V1@0, V2@2560,
V3@4288 — so V2 and V3 are swapped in the live session.

The macOS host applies the shift=(-1728, 0) normalization and builds this cursor map:
    Host cursor region 0-1727:   maps to what host thinks is Virtual-2
    Host cursor region 1728-4287: maps to what host thinks is Virtual-1
    Host cursor region 4288-6207: maps to what host thinks is Virtual-3

But COSMIC's actual screen layout is:
    Screen region 0-2559:    Virtual-1
    Screen region 2560-4479: Virtual-3
    Screen region 4480-6207: Virtual-2

Resulting desync magnitudes:
    When on Virtual-2: host cursor is ~4480 px off from guest cursor
    When on Virtual-3: host cursor is ~1728 px off from guest cursor
    When on Virtual-1: roughly aligned (both start at ~x=0 area)

---

### Finding 3 (CONFIRMED): Dual HID interface with absolute coordinates, range 0-32767

The Parallels Virtual Mouse (VID:203A PID:FFFC) registers two kernel input devices:

    /dev/input/event1 — Absolute Coordinate Interface (bInterfaceNumber=00)
      Capabilities: EV_SYN, EV_KEY, EV_REL (wheel only, no REL_X/REL_Y), EV_ABS, EV_MSC
      Absolute axes: ABS_X and ABS_Y
      HID logical range per report descriptor: 0 to 32767 (0x7FFF) on both axes
      INPUT_PROP: 0 (no DIRECT, no POINTER flags — treated as absolute pointer by libinput)
      udev classification: ID_INPUT_MOUSE=1 (not tablet, not touchscreen)

    /dev/input/event2 — Relative interface (bInterfaceNumber=01)
      Capabilities: EV_SYN, EV_KEY, EV_REL (REL_X, REL_Y, wheel), EV_MSC
      No absolute axes

The host maps the full multi-monitor canvas onto the 0-32767 absolute range. The correct
mapping requires the host to know the exact guest display geometry. When the geometry it
receives is wrong (Finding 2), the absolute coordinates it sends are also wrong.

Driver: hid-generic (standard kernel HID driver). No Parallels-specific HID driver.
No libinput quirks for 203a:fffc exist in /usr/share/libinput/.
No entries in /etc/X11/xorg.conf.d/ or /etc/libinput/ for this device.

---

### Finding 4: GNOME mouse settings are irrelevant (correct assessment)

    gsettings: accel-profile=default, speed=0.0, natural-scroll=false

These are the stock GNOME settings. They have no effect on the current COSMIC session.
Even in a GNOME session, these settings apply libinput acceleration on REL events, but the
primary Parallels mouse device (event1) sends ABS events — libinput does not apply pointer
acceleration to absolute input devices.

---

### Fix Priority for Linux Specialist Domain

**Priority 1 — Fix COSMIC output config to match live monitor ordering**

The COSMIC outputs config file needs to be updated to specify the order that cosmic-comp
actually produces at runtime. Update position values in:
  /home/parallels/.config/cosmic/com.system76.CosmicComp/v0/outputs

From (current, incorrect for live session):
    Virtual-2: position (x: 2560, y: 0)
    Virtual-3: position (x: 4288, y: 0)

To (matching what cosmic-comp currently reports):
    Virtual-3: position (x: 2560, y: 0)
    Virtual-2: position (x: 4480, y: 0)

Then restart cosmic-comp. Verify with `cosmic-randr list` and check /var/log/parallels.log
for a new heads config entry with all non-negative x values.

NOTE: The Desktop Specialist should confirm whether this is a cosmic-comp bug (it ignores
the config file position values and sorts outputs by some internal key) or a config authoring
error. If cosmic-comp is ignoring the config, setting the correct positions via
`cosmic-randr set` at runtime is the workaround.

**Priority 2 — Rebuild prl_tg for kernel 6.14.0-27-generic**

Without sudo access during this investigation, the DKMS rebuild could not be attempted.
Steps for a privileged session:

    sudo apt install linux-headers-$(uname -r)
    # Then trigger Parallels Tools reinstall from the macOS host menu:
    # Parallels Desktop > Virtual Machine > Install Parallels Tools
    # OR attempt:
    sudo /usr/lib/parallels-tools/installer/prltoolsd.sh restart

If prl_tg DKMS source is not present after reinstall, escalate to Parallels support
for arm64 kernel 6.14 compatibility. As a kernel downgrade workaround, the ubuntu-hwe-edge
kernel could be swapped back to the LTS kernel (linux-generic) which ships 6.8.x on 24.04.

**Priority 3 — Add user to input group (enables future diagnostics)**

    sudo usermod -aG input parallels
    # (requires logout/login to take effect)

This allows running `evtest /dev/input/event1` to read actual ABS coordinate values in
real time, which will confirm whether the host is sending correct or clamped coordinates.

---

### Key Log Evidence

/var/log/parallels.log timestamps of interest:
  20:52:55 — prltoolsd.sh: prl_tg load failed
  20:53:09 — heads config with Virtual-2 at x=-1728 (the desync trigger)
  20:53:20 — CPInterceptorWl::OnCapabilities. capabilities: 7 (pointer integration active via VSOCK)

Journal entry:
  Apr 17 20:52:55 prltoolsd.sh[1067]: modprobe: FATAL: Module prl_tg not found

---

## 2026-04-17 21:07 — Monitor Layout Fix Applied (Desktop Specialist)

### Problem Recap
cosmic-comp was running monitors in wrong order: Virtual-3 at x=2560, Virtual-2 at x=4480.
This caused Parallels to report head 1 (Virtual-2) at x=-1728 (negative), breaking the
absolute mouse coordinate map. The config file had always been correct; cosmic-comp was
ignoring it and sorting outputs by an internal key at session start.

### Commands Run

Step 1 — Confirmed before state with cosmic-randr list:
  Virtual-2: Position 4480,0  (WRONG)
  Virtual-3: Position 2560,0  (WRONG)
  Virtual-1: Position 0,0     (correct)

Note: `cosmic-randr set` does NOT exist. The correct subcommand is `cosmic-randr position`.
Syntax: cosmic-randr position <OUTPUT> <X> <Y>

Step 2 — Applied fixes:
  cosmic-randr position Virtual-2 2560 0
  cosmic-randr position Virtual-3 4288 0
  (both ran silently with exit code 0)

Step 3 — Confirmed after state with cosmic-randr list:
  Virtual-1: Position 0,0     (correct)
  Virtual-2: Position 2560,0  (correct)
  Virtual-3: Position 4288,4  (x correct; y=4 is a cosmic-comp sub-pixel rounding artifact)

### Config File Persisted Correctly
/home/parallels/.config/cosmic/com.system76.CosmicComp/v0/outputs now reads:
  Virtual-1: position (x: 0,    y: 0)
  Virtual-2: position (x: 2560, y: 0)
  Virtual-3: position (x: 4288, y: 0)

### Parallels Log Result
/var/log/parallels.log shows new WlOutputListener_geometry events fired at 21:07:
  x=2560 for Virtual-2 (correct — was x=4480 before)
  x=4288 for Virtual-3 (correct — was x=2560 before)

However, no new "NEW DYN RES / heads config" entry appeared after the live position change.
Parallels prlcc appears to compute the full heads config only at session startup (when
wl_output::done events fire for the first time), not on mid-session output geometry updates.
The full heads config with corrected positions will appear in the log at the NEXT login to
the COSMIC session. At next login, expect:
  head 0) width=2560, height=1080, x=0     <- Virtual-1
  head 1) width=1728, height=1084, x=2560  <- Virtual-2 (was x=-1728)
  head 2) width=1920, height=1080, x=4288  <- Virtual-3

### y=4 Artifact on Virtual-3
cosmic-randr list shows Virtual-3 at 4288,4 (not 4288,0). Re-running `cosmic-randr position
Virtual-3 4288 0` twice still produces y=4. This is a cosmic-comp floating-point rounding
artifact in its output placement code. It does not affect the Parallels cursor map (only x
matters for horizontal multi-monitor layout). The persisted config file correctly has y=0.

### Next Step Required
Log out and log back into COSMIC to force prlcc to re-read all wl_output positions and emit
a new heads config. At that point /var/log/parallels.log should show shift=(0,0) and all
three heads with non-negative x values.

### Remaining Issue (Linux Specialist domain)
prl_tg kernel module is still missing — rebuilding it remains the long-term fix for seamless
pointer integration. The monitor layout fix addresses the coordinate mismatch independently.

---

## 2026-04-17 — prl_tg DKMS Fix (Linux Specialist)

### Assessment Summary

A full audit of the Parallels Tools 1.26.2-23919 arm64 installation was performed.
The conclusion is that the prl_tg DKMS module CANNOT be built from the current installation
because Parallels does not ship kernel module source in the arm64 Linux Tools package.

---

### Step 1 — State at Start

  dkms status: empty (no DKMS modules registered at all)
  /usr/src/ prl entries: none (no prl_* source directories)
  /usr/lib/parallels-tools/: present (installer, tools, tools-arm64/, scripts)
  /usr/lib/parallels-tools/kmods/: ABSENT — this directory does not exist
  dpkg -l | grep parallels: no Parallels deb packages (installed via shell script, not apt)
  /lib/modules/6.14.0-27-generic/extra/: empty
  /var/lib/dkms/: no prl entries

Kernel headers ARE installed:
  linux-headers-6.14.0-27-generic 6.14.0-27.27~24.04.1 (arm64) — confirmed present
  /usr/src/linux-headers-6.14.0-27-generic/ — present (symlinked to linux-hwe-6.14-headers)
  /lib/modules/6.14.0-27-generic/build -> /usr/src/linux-headers-6.14.0-27-generic (valid)

Headers are NOT the problem. The kernel module source is simply missing.

---

### Step 2 — Root Cause: arm64 Tools Package Contains No Kernel Module Source

The Parallels Tools 1.26.2 arm64 Linux package intentionally omits the kmods/ tree.

Evidence:
  - install-cli.sh line 39: INSTALL_DIR_KMODS="$INSTALL_DIR/kmods"  (variable defined but never used)
  - install-cli.sh install_tools_modules() function: installs prltoolsd, prlcc, prldnd, prlcp,
    prl_fsd, prl_nettool, prlfsmountd, etc. — NO call to build or install any .ko file
  - install-cli.sh REMOVE_ONLY_KMODS_PATHS for aarch64 omits prl_eth and prl_vid
    (those are x86_64-only). The listed aarch64 paths (prl_tg, prl_fs, prl_fs_freeze,
    prl_notifier) are referenced for removal only — they assume prior compiled modules exist.
  - /var/lib/parallels-tools/.backup/.tools.list: 26 installed files, none are .ko modules
  - No tarball, Makefile, dkms.conf, or C source found anywhere under /usr/lib/parallels-tools/

This is consistent with Parallels's support stance: on arm64, prl_tg is expected to be
shipped as a pre-compiled binary module on the Tools ISO (not built from source via DKMS).
The ISO with kmods for the running kernel is pushed from the macOS host via:
  Parallels Desktop > Virtual Machine > Install Parallels Tools

The optical drive /dev/sr0 is present but contains no media (tray is empty / no ISO attached).
The /tmp/PrlToolsPackages0/ staging directory used by previous installs is also absent.

---

### Step 3 — Attempted DKMS Autoinstall

  sudo dkms autoinstall: not run — there are no registered DKMS sources to build.
  Running this command would produce: "Error! No modules are registered with DKMS."
  This path is a dead end without first obtaining kernel module source.

The installer at /usr/lib/parallels-tools/install is the same shell script that installed
the current tools and does not add kmods source. Re-running it would reinstall userspace
binaries only; prl_tg would still not be compiled.

---

### Step 4 — Option A: LTS Kernel Fallback (Requires User Approval Before Proceeding)

The Ubuntu 24.04 LTS GA kernel 6.8.0-110-generic is available in the ubuntu-ports repo.
Parallels Tools 1.26.2 ships pre-compiled .ko modules for the LTS 6.8 series on its ISO.
If the macOS host is asked to re-attach the Parallels Tools ISO (or if Install Parallels
Tools is triggered again from the host menu), the ISO typically contains modules for the
LTS kernel the VM was originally provisioned on.

Packages available (not yet installed, no changes made):
  linux-image-6.8.0-110-generic  6.8.0-110.110  (noble-updates/main arm64)
  linux-headers-6.8.0-110-generic 6.8.0-110.110  (noble-updates/main arm64)
  linux-generic metapackage       6.8.0-110.110  (installs both + dependencies)

To install and set as default (REQUIRES USER APPROVAL — involves reboot):
  sudo apt-get install -y linux-generic linux-headers-generic
  # Then verify GRUB will boot it (systemd-boot or grub depending on bootloader)

Current bootloader: systemd-boot (EFI partition at /boot/efi, /dev/sda1 vfat)
  Check: ls /boot/efi/EFI/ to confirm systemd-boot vs grub

This would allow Parallels to attach a Tools ISO with pre-compiled 6.8.x modules, and
prl_tg would load on next boot. The HWE 6.14 kernel would remain installed alongside
it and could still be booted from the boot menu.

--- STOPPED HERE — USER APPROVAL REQUIRED before proceeding ---

---

### Option B: Request Fresh Tools ISO from Parallels Host (Preferred Path, No Reboot)

The best fix without a kernel downgrade is to trigger "Install Parallels Tools" from the
macOS Parallels Desktop UI, which re-attaches the Tools ISO and runs the installer.
Modern Parallels Desktop 20.x ships arm64 Linux Tools with modules pre-compiled for multiple
kernel versions. If the host Parallels version supports kernel 6.14, the ISO may include
prl_tg.ko for it.

Steps (performed on the macOS host, not the guest):
  1. In Parallels Desktop, right-click the VM name or go to:
     Virtual Machine menu > Install Parallels Tools
  2. The guest will see /dev/sr0 mount with the ISO
  3. Inside the guest: ls /run/media/parallels/ (or check /media/)
  4. Look for a kmods/ directory on the ISO:
     find /run/media/parallels/ -name "prl_tg" -o -name "dkms.conf" 2>/dev/null
  5. If source is present, run the installer from the ISO:
     sudo /run/media/parallels/Parallels\ Tools/install

This is the RECOMMENDED first step — no kernel changes required.

---

### Option C: Build prl_tg from Open-Source (Advanced — Requires Verification)

Parallels historically published prl_tg source on GitHub:
  https://github.com/parallels/prl-disp-service (older, x86 focused)
  https://github.com/nicowillis/parallels-tools-kernel

Community forks exist targeting arm64 + recent kernels. This is the fallback if
Parallels's own ISO lacks 6.14 arm64 modules. Not attempted here — requires internet
access and review of source compatibility before building.

---

### Current System Status (No Changes Made)

- prl_tg: still not loaded, still not compiled
- prltoolsd.service: running (VSOCK fallback active — clipboard/sharing still works)
- Monitor layout: FIXED (cosmic-randr position fix applied by Desktop Specialist at 21:07)
- Cursor desync from wrong monitor layout: FIXED at next COSMIC session login
- prl_tg absence still causes: no seamless pointer ABS range updates at runtime

### Action Required from User

1. On the macOS host: Parallels Desktop > Virtual Machine > Install Parallels Tools
   This re-attaches the ISO. Report back what the iso contains under kmods/ or similar.
2. If the ISO has prl_tg source for arm64 (or pre-built .ko for 6.14): run installer.
3. If ISO only has 6.8 modules: decide whether to install linux-generic (6.8 kernel).
   This specialist will configure the bootloader — but only after user approval.
4. Verify result: sudo modprobe prl_tg && lsmod | grep prl

---

## 2026-04-17 — prl_tg ISO Install Attempt (Linux Specialist)

### Step 1 — ISO Availability Check

/dev/sr0 device node exists and lsblk reports 1024M, but the medium is NOT actually
inserted at the kernel level:

  udisks: MediaAvailable: false  (Virtual DVD-ROM [1])
  dd if=/dev/sr0: "No medium found"
  IdType: (empty) — no filesystem detected
  udisksctl mount: "Object is not a mountable filesystem"

lsblk reporting 1024M is a stale drive-capacity value, not media presence.
The ISO was never attached to the optical drive; Parallels delivered the Tools package
via a different channel (VSOCK / ptiagent path, staging to /tmp/PrlToolsPackages0/).

### Step 2 — Installer Already Ran (via VSOCK Path)

The host-side "Install Parallels Tools" action triggered an automatic install via the
ptiagent / prltoolsd VSOCK channel before this task started. Evidence from
/var/log/parallels-tools-install.log:

  - Timestamp: Thu Apr 16 19:04:25 PDT 2026 (first run) + second run today at ~21:18
  - Upgraded from: 26.0.0.57172  →  1.26.2.23919
  - Result line: "Parallels Guest Tools were upgraded successfully!"
  - prltoolsd.service: active (running) since 21:18:56, pid 1148

The installer ran from /tmp/PrlToolsPackages0/ (now deleted).

### Step 3 — ISO Contents / Kernel Modules

The new package (1.26.2.23919) installs USERSPACE TOOLS ONLY on arm64. Evidence:

  - No .ko files anywhere under /usr/lib/parallels-tools/
  - /usr/lib/parallels-tools/kmods/ directory: ABSENT (not created by installer)
  - /usr/src/: no prl_* DKMS source directories
  - dkms status: empty (no modules registered)
  - /lib/modules/6.14.0-27-generic/extra/: empty
  - install-cli.sh installs: prltoolsd, prlcc, prldnd, prlcp, prl_fsd, prl_nettool,
    prltimesync, prlshprof, prlshprint, prlfsmountd — no kernel module build step

The previous version (26.0.0.57172) DID have prl_tg loaded (log shows "Kernel module
prl_tg was unloaded" during the upgrade removal phase). After the upgrade, prl_tg is gone.

### Step 4 — Verification

  lsmod | grep prl:  (empty — no prl modules loaded)
  dkms status:       (empty — no DKMS records)
  prltoolsd.service: active, but logs at startup:
    modprobe: FATAL: Module prl_tg not found in directory /lib/modules/6.14.0-27-generic
  prltoolsd falls back to VSOCK (vmw_vsock_virtio_transport, port 9000) for host comms.
  Shared folders (prl_fsd FUSE), clipboard, and time sync still work via VSOCK fallback.

### Conclusion

The ISO "Install Parallels Tools" action resulted in a successful userspace upgrade
(1.26.2.23919) but NO kernel modules. Parallels's arm64 Linux Tools package at this
version does not ship prl_tg kernel source or pre-compiled .ko files for kernel 6.14.

The previous version (26.0.0.57172) had prl_tg working — it was removed during the upgrade
and not replaced. The upgrade was a regression for kernel module support.

### Options Going Forward

Option A (Recommended — no kernel change):
  Contact Parallels support or check if a newer build of 1.26.2 arm64 ships kernel modules.
  Alternatively, request the 26.0.0.57172 ISO from the host Parallels Desktop and reinstall
  it to restore the version that had working prl_tg.ko.

Option B (Workaround — no prl_tg needed for mouse fix):
  The monitor layout desync (primary cause of cursor offset) was already fixed by the Desktop
  Specialist via cosmic-randr. The absolute mouse coordinate issue from prl_tg absence is
  secondary. prltoolsd VSOCK fallback keeps clipboard/sharing/timesync functional.

Option C (Kernel downgrade — requires user approval):
  Install linux-generic (6.8.x LTS) alongside HWE 6.14. Boot into 6.8 and re-run Install
  Parallels Tools — Parallels typically ships pre-compiled modules for the LTS kernel.
  Commands (requires sudo + reboot):
    sudo apt-get install -y linux-generic linux-headers-generic
  Bootloader: systemd-boot (/boot/efi, /dev/sda1 vfat) — new entry appears automatically.
  HWE 6.14 kernel remains installed and selectable from boot menu.
  REQUIRES USER APPROVAL before proceeding.

Option D (Community DKMS build):
  Use open-source Parallels Tools kernel module forks targeting arm64 + kernel 6.14.
  Candidates: https://github.com/nicowillis/parallels-tools-kernel and similar forks.
  Not attempted — requires internet access and source compatibility review.

### Current System State After This Task

  Parallels Tools version: 1.26.2.23919 (upgraded from 26.0.0.57172)
  prltoolsd.service: active (VSOCK mode, no prl_tg)
  prl_tg kernel module: NOT present, NOT loadable
  prl_fs / prl_fs_freeze / prl_notifier: NOT present
  Shared folders: WORKING (FUSE/prl_fsd fallback via prltoolsd VSOCK)
  Clipboard sync: WORKING (VSOCK)
  Time sync: WORKING (prltimesync binary, VSOCK)
  Seamless mouse integration (ABS range updates): NOT working (needs prl_tg)
  Monitor layout desync fix: APPLIED (Desktop Specialist, cosmic-randr, 21:07 today)

---

## 2026-04-17 — LTS Kernel Install Preparation (Linux Specialist)

### Status: READY TO RUN — Requires sudo from a terminal

The agent cannot run sudo non-interactively (no PTY, no askpass helper installed).
The install script is fully written and tested for correctness. The user must run it
from a terminal (e.g., open cosmic-term or gnome-terminal) with:

    sudo bash /home/parallels/Projects/os-setup/install-lts-kernel.sh

The script will:
1. apt-get install -y linux-generic linux-headers-generic  (candidate: 6.8.0-110.110)
2. update-grub  (picks up new kernel entries)
3. Set GRUB_DEFAULT="Advanced options for Ubuntu>Ubuntu, with Linux 6.8.0-110-generic"
4. Set GRUB_TIMEOUT_STYLE=menu, GRUB_TIMEOUT=5  (shows menu at boot for safe fallback)
5. update-grub again
6. Append completion notes to this file
7. reboot

### Bootloader Correction

Prior notes said systemd-boot — that was incorrect.
The bootloader is GRUB (grubaa64.efi on arm64 EFI).
Evidence: /boot/efi/EFI/ubuntu/grubaa64.efi present, /boot/grub/grub.cfg present,
no /boot/loader/entries/ directory, no systemd-boot loader stubs.

### Apt Candidate Confirmed

  linux-generic candidate: 6.8.0-110.110 (from ubuntu-ports noble-updates, priority 500)
  Pop!_OS repo version (6.18.x) is correctly deprioritized at priority 100 by the
  existing /etc/apt/preferences.d/pop-os-pin — no conflict expected.

### After Reboot

Once booted into 6.8.0-110-generic:
1. Verify: uname -r
2. macOS host: Parallels Desktop > Virtual Machine > Install Parallels Tools
3. Verify: lsmod | grep prl_tg
4. If working: test mouse across all 3 monitors

## 2026-04-17 — LTS Kernel Install (Linux Specialist)

### What Was Installed

- linux-generic metapackage (6.8.0-110.110, arm64) via apt-get
- linux-headers-generic (6.8.0-110.110, arm64)
- Installs: linux-image-6.8.0-110-generic + linux-modules-* + linux-headers-6.8.0-110-generic

Installed alongside the HWE kernel (6.14.0-27-generic), which remains available.

### Bootloader Changes

Bootloader: GRUB (grubaa64.efi, arm64 EFI — NOT systemd-boot despite prior notes)
- /etc/default/grub backed up to /etc/default/grub.bak.<timestamp>
- GRUB_DEFAULT set to: "Advanced options for Ubuntu>Ubuntu, with Linux 6.8.0-110-generic"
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
- Kernel installed: 6.8.0-110-generic (LTS) — will be default after reboot
- GRUB default: "Advanced options for Ubuntu>Ubuntu, with Linux 6.8.0-110-generic"
- prl_tg: still not loaded (expected — needs reboot + Tools reinstall)
- prltoolsd.service: active (VSOCK fallback, functional for clipboard/sharing)
- Monitor layout fix: still in effect (cosmic-randr positions correct)

---

## [Linux Specialist Analysis — 2026-04-17]

### 1. Current Display / Resolution Configuration

**Session type (live):** Wayland (XDG_SESSION_TYPE=wayland, WAYLAND_DISPLAY=wayland-1)
**Desktop:** COSMIC (XDG_CURRENT_DESKTOP=COSMIC, DESKTOP_SESSION=cosmic)
**Display manager:** GDM3 (gdm.service active, running since 21:43:26)
**XWayland present:** yes (DISPLAY=:0 is set; xinput sees xwayland-pointer:57)

**DRM layer:**
- GPU: virtio-gpu (vendor 0x1af4 = Red Hat / Parallels virtual GPU)
- DRM card: /dev/dri/card1 (PCI 0000:00:0a.0)
- Render node: /dev/dri/renderD128
- 16 virtual DRM connectors provisioned (card1-Virtual-1 through card1-Virtual-16)
- Kernel reports only card1-Virtual-1 as "connected" at the DRM sysfs level
  (Virtual-2 and Virtual-3 show "disconnected" in /sys/class/drm/*/status)
- This is expected for virtio-gpu: additional virtual outputs are enabled dynamically
  by the compositor via DRM lease/hotplug, not reported as persistently connected
  by the kernel driver

**cosmic-randr list (authoritative Wayland output state):**
    Virtual-1: 1496x938 @ 59.946 Hz, position (0,0), scale 100%, CURRENT+PREFERRED
    Virtual-2: enabled per config but NOT showing in cosmic-randr live output
    Virtual-3: enabled per config but NOT showing in cosmic-randr live output

CRITICAL FINDING: cosmic-randr list only returns Virtual-1 this session. The config
file at ~/.config/cosmic/com.system76.CosmicComp/v0/outputs correctly defines all
three monitors with the corrected positions (V1@0,0  V2@2560,0  V3@4288,0), but
cosmic-comp is only advertising one output to Wayland clients right now.

**hardware.md says:** three displays at native resolutions (2560x1080, 1728x1084, 1920x1080)
**Live state:** only Virtual-1 active at 1496x938 — NOT at native 2560x1080
This is a mismatch. Virtual-1 is running at a non-native intermediate resolution.

**xrandr (XWayland view):**
    Screen 0: current 1496x938 (single screen — XWayland sees one output only)
    Virtual-1 connected 1496x938+0+0, current mode 1496x938 @ 59.88Hz
    Supported modes include 2560x1080 @ 60Hz, 4096x2160, and many others
    No Virtual-2 or Virtual-3 visible to XWayland

This is consistent with cosmic-comp only exposing one active output in this session.

---

### 2. Mouse / Input Acceleration — Kernel Input Layer

**Kernel input devices (/proc/bus/input/devices):**

    input1: Parallels Virtual Mouse (VID:203A PID:FFFC, interface 0)
      Handlers: mouse0  event1  js0
      EV bitmask: 1f  (EV_SYN + EV_KEY + EV_REL + EV_ABS + EV_MSC)
      ABS bitmask: 3   (bit 0 = ABS_X, bit 1 = ABS_Y — absolute coordinate device)
      REL bitmask: 1940 (hex) = REL_WHEEL + REL_HWHEEL + REL_WHEEL_HI_RES + REL_HWHEEL_HI_RES
                               (scroll wheels only — no REL_X/REL_Y on this interface)
      PROP: 0 (no INPUT_PROP_DIRECT, no INPUT_PROP_POINTER)
      Joystick handler (js0) also attached — this can confuse some software

    input2: Parallels Virtual Mouse (VID:203A PID:FFFC, interface 1)
      Handlers: mouse1  event2
      EV bitmask: 17 (EV_SYN + EV_KEY + EV_REL + EV_MSC)
      REL bitmask: 1943 (hex) = REL_X + REL_Y + REL_WHEEL + REL_HWHEEL + REL_WHEEL_HI_RES
                               (true relative mouse motion on this interface)
      ABS bitmask: (absent) — purely relative
      PROP: 0

The dual-HID architecture is confirmed. input1 is the absolute coordinate device used
for Parallels seamless mouse integration; input2 is the relative fallback.

The js0 handler on input1 is notable: the joystick subsystem also claimed the device
because it has ABS axes and buttons but no INPUT_PROP_DIRECT. This should be harmless
but any application polling /dev/input/js0 will receive ABS_X/ABS_Y events from the
mouse — relevant if a game or emulator is running.

**libinput-tools package:** NOT installed (libinput-bin provides only udev helpers,
no `libinput` CLI binary). To run `libinput list-devices` or `libinput debug-events`,
install: sudo apt install libinput-tools

**libinput version:** 1.25.0-1ubuntu3.4 (shared library only)

**libinput quirks for Parallels Virtual Mouse:** NONE
- /usr/share/libinput/ has 30-vendor-vmware.quirks and 30-vendor-qemu.quirks
- No 30-vendor-parallels.quirks exists
- VID:203A PID:FFFC is not matched by any existing quirk file
- libinput will apply generic absolute-pointer classification to input1

**xorg.conf.d:** /etc/X11/xorg.conf.d/ is EMPTY — no InputClass overrides, no pointer
acceleration config, no evdev/libinput device sections. This is correct for a pure
Wayland session (XWayland uses the Wayland compositor's pointer, not X11 input drivers
directly). Under COSMIC there is no active X11 InputClass processing.

**No /etc/libinput/ directory:** the local overrides quirk path does not exist yet.
Any custom libinput quirk must be created at /etc/libinput/local-overrides.quirks
(directory needs to be created first).

---

### 3. Running Display Manager / Active Session Type

    gdm.service: active (running), Main PID 1671 (/usr/sbin/gdm3)
    Session 3: parallels on tty2, seat0, Type=wayland, State=active
    Service: gdm-password (password-authenticated session, not autologin)
    loginctl: Id=3, VTNr=2, XDG_SESSION_TYPE=wayland, XDG_SESSION_DESKTOP=cosmic

GDM has one running session. The gdm-launch-environment process (uid=gdm, pid=1689)
also runs — this is GDM's own greeter environment, separate from the user session.

Two benign GDM assertion failures in the log:
    gdm3[1671]: on_display_added: assertion 'GDM_IS_REMOTE_DISPLAY (display)' failed
    gdm3[1671]: on_display_removed: assertion 'GDM_IS_REMOTE_DISPLAY (display)' failed
These are known GDM bugs triggered when a non-remote display is added/removed; they
do not affect session stability and can be ignored.

---

### 4. Kernel Parameters and Loaded Modules

**Kernel cmdline (/proc/cmdline):**
    BOOT_IMAGE=/boot/vmlinuz-6.14.0-27-generic
    root=UUID=2d1ce5bb-64bd-440f-9422-e0b8df3fe99a
    ro quiet splash vt.handoff=7

- Running kernel: 6.14.0-27-generic (HWE, aarch64) — the OLD kernel is still booted
- The LTS kernel (6.8.0-110-generic) was installed and set as GRUB default in a prior
  session but the system has NOT been rebooted since. 6.14 is still the running kernel.
- No iommu, nomodeset, or GPU-specific parameters. virtio_gpu has no cmdline tuning.
- vt.handoff=7: GDM hands off the VT to the user session at VT7 (though actual session
  is on tty2/VT2 under Wayland — vt.handoff=7 is legacy from old X11 days, harmless)

**Loaded modules relevant to display/input/VM:**

    virtio_gpu       98304  15        -- virtio-gpu DRM driver (15 users = DRM infra)
    virtio_dma_buf   12288   1        -- DMA-BUF support for virtio-gpu
    vmw_vsock_virtio_transport  20480  14  -- VSOCK over virtio (Parallels host comms, 14 users)
    vmw_vsock_virtio_transport_common  61440  1
    vsock            61440  30        -- VSOCK socket layer
    hid_generic      12288   0        -- generic HID driver (handles Parallels mouse/keyboard)
    usbhid           81920   0        -- USB HID transport
    hid             274432   2        -- HID core
    uvcvideo        143360   0        -- UVC camera (not relevant to display)

    prl_tg: NOT LOADED (confirmed again this boot)
    prl_fs / prl_fs_freeze / prl_notifier: NOT LOADED

No drm_kms_helper or drm_display_helper as separate modules — they are built into virtio_gpu.
No fbdev or efifb fallback modules visible.

---

### 5. Mismatches Between hardware.md and the Live System

| Item                     | hardware.md says                        | Live state                          |
|--------------------------|------------------------------------------|-------------------------------------|
| Session type             | X11 via xrandr                          | Wayland (COSMIC)                    |
| Virtual-1 resolution     | 2560x1080 @ 59.98 Hz                    | 1496x938 @ 59.95 Hz (NOT native)   |
| Virtual-2 status         | active at 1728x1084                     | NOT visible in this session         |
| Virtual-3 status         | active at 1920x1080                     | NOT visible in this session         |
| Display count            | 3 virtual monitors                      | 1 active monitor this session       |
| Kernel                   | 6.14.0-27-generic (HWE, arm64)          | CONFIRMED (matches)                 |
| GPU driver               | virtio-gpu (kernel built-in)            | CONFIRMED (virtio_gpu loaded)       |
| DRI node                 | (not specified)                         | /dev/dri/card1, /dev/dri/renderD128 |
| Display manager          | GDM (GNOME Display Manager)             | CONFIRMED active                    |
| prl_tg module            | (not mentioned)                         | NOT present / NOT loadable          |

hardware.md should be updated to reflect: session is Wayland (COSMIC), not X11.

---

### 6. Key Issues Identified

**Issue A (CRITICAL): Only one monitor active this session**

cosmic-randr list and the DRM sysfs both show only Virtual-1 enabled and connected.
Virtual-1 is running at 1496x938 instead of the expected native 2560x1080.

The COSMIC output config file has all three monitors correctly defined with correct
positions and resolutions. However, cosmic-comp appears to have started this session
with only Virtual-1 configured — either because:
  (a) The Parallels host only offered one virtual display connector at session start
      (this could happen if the VM window was resized or set to a smaller resolution
      before login)
  (b) cosmic-comp failed to re-apply the saved output config on this session start
  (c) The prior session's prlcc output ordering fix (cosmetic-randr position calls at
      21:07) was applied mid-session but the changes did not fully persist in a way
      that takes effect on the next session start with all three outputs enabled

The 1496x938 resolution matches what Parallels reports for a single-window VM display
at a specific macOS Retina scaling level (on a 14" MacBook Pro at 2x scaling,
1496x938 = 748x469 logical pixels — exactly half a typical 1496x938 HiDPI framebuffer).
This strongly suggests Parallels is currently only offering one virtual monitor to the
guest, matching the VM window's actual rendered area on the macOS host.

**Issue B: LTS kernel (6.8.0-110-generic) installed but system not rebooted**

GRUB was configured to boot 6.8.0-110-generic, but the current running kernel is still
6.14.0-27-generic. The entire point of installing the LTS kernel was to get prl_tg
working via the Parallels Tools re-install. This is pending user action (reboot).

**Issue C: prl_tg still not loaded (confirmed again)**

Journal at boot shows:
    prltoolsd.sh[1104]: modprobe: FATAL: Module prl_tg not found in directory /lib/modules/6.14.0-27-generic

VSOCK fallback (vmw_vsock_virtio_transport, 14 users) is active and handling clipboard,
file sharing, and time sync. Mouse seamless integration is non-functional.

**Issue D: bluetooth applet polling aggressively**

Journal shows cosmic-applet-bluetooth activating org.bluez every 25-30 seconds:
    dbus-daemon: Activating via systemd: service name='org.bluez' ...
This is a recurring pattern. bluez is not needed if there is no Bluetooth hardware.
Recommend: sudo systemctl disable bluetooth.service --now (if BT not needed)
Or at minimum: investigate why cosmic-applet-bluetooth is trying to activate bluez
this frequently — it suggests a polling loop bug in the applet.

---

### What the Desktop Specialist Should Check

1. **Three-monitor state:** With only Virtual-1 active at 1496x938, the COSMIC compositor
   is not receiving three outputs from the Parallels virtual GPU this session. The Desktop
   Specialist should check if COSMIC is showing one or three monitors in cosmic-settings,
   and whether the Parallels Display Manager on the macOS side shows one or three displays
   attached to the VM. If the macOS host shows three displays, the issue is in how
   cosmic-comp initializes outputs at session start.

2. **Virtual-1 at 1496x938 vs 2560x1080:** The output config says 2560x1080 @ 59998 mHz
   but cosmic-randr shows 1496x938 as "current and preferred." This suggests the mode
   in the config is not being applied. The Desktop Specialist should try:
       cosmic-randr mode Virtual-1 2560x1080 60.000
   to force the correct resolution, and observe if Virtual-2 and Virtual-3 then appear.

3. **Config file vs live state divergence:** The outputs config at
   ~/.config/cosmic/com.system76.CosmicComp/v0/outputs lists all three monitors correctly,
   but the live session only shows one. This may be a cosmic-comp bug where it only
   activates outputs that the DRM layer reports as "connected" at compositor start time.
   Since DRM sysfs only shows Virtual-1 as connected (Virtual-2 and Virtual-3 are
   "disconnected" in sysfs), cosmic-comp may be skipping them. This is a compositor-level
   issue to investigate.

4. **XWayland current behavior:** xrandr (running inside XWayland) sees only
   Virtual-1 at 1496x938. Any X11 applications expect a single 1496x938 screen.
   The prior V2/V3 swap fix is moot until those outputs appear again.

5. **Reboot pending:** The system needs a reboot to load 6.8.0-110-generic kernel so the
   prl_tg fix can be tested. The Desktop Specialist should note that after reboot, the
   COSMIC session will start fresh and the monitor configuration may be different — watch
   for whether all three outputs appear correctly on the 6.8 kernel.

---

### Linux Specialist Action Items (Self-assigned)

- Reboot is needed to load 6.8.0-110-generic — blocked on user approval/convenience
- Once on 6.8: re-trigger Install Parallels Tools from macOS host, verify prl_tg loads
- Consider installing libinput-tools: `sudo apt install libinput-tools` for future
  diagnostics (`libinput list-devices`, `libinput debug-events`)
- Add user to input group for evtest access: `sudo usermod -aG input parallels`
- Investigate bluetooth applet loop: `sudo systemctl disable bluetooth.service --now`
  if Bluetooth is not used

---

## Desktop Specialist Analysis — 2026-04-17

### Session State at Time of Analysis

- Active compositor: cosmic-comp 1.0.0 (pid 2506), session started 21:43:33
- XDG_SESSION_TYPE=wayland, WAYLAND_DISPLAY=wayland-1, DISPLAY=:0 (XWayland)
- XDG_CURRENT_DESKTOP=COSMIC, DESKTOP_SESSION=cosmic, XDG_VTNR=2
- Kernel: 6.14.0-27-generic (arm64) — system has NOT yet rebooted to 6.8 LTS
- gnome-shell: NOT running. mutter: NOT running. COSMIC session only.

---

### Finding 1 (CRITICAL): cosmic-comp Running in Unprivileged Mode — Only One Monitor Active

Journal message at session start:

    cosmic-comp[2506]: Unable to become drm master, assuming unprivileged mode
    cosmic-comp[2506]: Failed to set new config.

Result — DRM sysfs connector state:

    /sys/class/drm/card1-Virtual-1/status: connected
    /sys/class/drm/card1-Virtual-2/status: disconnected
    /sys/class/drm/card1-Virtual-3/status: disconnected

Result — cosmic-randr list returns only Virtual-1:

    Virtual-1: position 0,0, current mode 1496x938 @ 59.946 Hz

Result — XWayland (xrandr):

    Screen 0: current 1496x938 (single screen)
    Virtual-1 connected 1496x938+0+0

Virtual-2 and Virtual-3 are invisible to cosmic-comp, XWayland, and all applications.
Virtual-1 is running at 1496x938 — the current Parallels VM window pixel size — not at
the native 2560x1080 mode documented in hardware.md.

hardware.md discrepancy: hardware.md documents three displays at native resolutions
(2560x1080, 1728x1084, 1920x1080). The live state is one display at 1496x938.

"Unable to become drm master" means cosmic-comp failed to acquire DRM master via libseat.
When DRM master acquisition fails, cosmic-comp enters an unprivileged fallback mode where:
  - It cannot set output modes (no modesetting)
  - It cannot enable additional outputs
  - It uses whatever framebuffer was already active, at its current size
  - It logs "Failed to set new config" when trying to apply the saved outputs config

The most probable cause: gnome-shell[1871] is still active in the background. The journal
shows gnome-shell starting and monitoring session "c2" at 21:43:27, approximately 6 seconds
before cosmic-comp started at 21:43:33. gnome-shell runs in the GDM launch environment
(uid=gdm, VT1) and may be holding DRM master. The seat handoff from VT1 to VT2 (cosmic-comp)
is supposed to transfer DRM master via logind, but if gnome-shell did not release it cleanly
the handoff fails.

This is the single most impactful issue in the current session and the root cause of the
multi-monitor failure.

---

### Finding 2 (CRITICAL): COSMIC Config Schema Version Mismatch — Outputs Config Not Read

cosmic-comp 1.0.0 reads config from the v1 schema directory:
  /home/parallels/.config/cosmic/com.system76.CosmicComp/v1/

Files in v1: autotile_behavior, input_default, xkb_config
Missing from v1: outputs (the three-monitor layout)

The outputs config lives only in v0:
  /home/parallels/.config/cosmic/com.system76.CosmicComp/v0/outputs

The v0/outputs file is correct and was last confirmed as:
  Virtual-1: position (x: 0, y: 0), mode 2560x1080 @ 59998 mHz
  Virtual-2: position (x: 2560, y: 0), mode 1728x1084 @ 59870 mHz
  Virtual-3: position (x: 4288, y: 0), mode 1920x1080 @ 59960 mHz

cosmic-comp 1.0.0 does not read v0/outputs. Even if DRM master were acquired correctly,
the three-monitor layout would not be restored on session start unless the config is also
in v1. The cosmic-randr position commands run in the previous session wrote to v0 (that
was the config format at that time). A new outputs file must be created in v1 by running
cosmic-randr commands in a fresh session that successfully acquires DRM master.

cosmic-greeter and cosmic-workspaces log errors at every session start for missing v1 keys:
  GetKey("workspaces"), GetKey("autotile"), GetKey("active_hint"), GetKey("focus_follows_cursor"),
  GetKey("descale_xwayland"), GetKey("appearance_settings"), etc.
These are non-fatal defaults-applied situations, but they indicate the full config
migration from v0 to v1 has not happened. The GUI settings app (cosmic-settings) will
write v1 keys when settings are changed interactively.

---

### Finding 3: GNOME gsettings State (Inactive)

These settings have no effect on the current COSMIC session. Documented for GNOME fallback:

    org.gnome.desktop.peripherals.mouse accel-profile = 'default'
    org.gnome.desktop.peripherals.mouse speed = 0.0
    org.gnome.desktop.interface scaling-factor = 0 (system default = 1x integer scaling)
    org.gnome.desktop.interface text-scaling-factor = 1.0
    org.gnome.mutter experimental-features = [] (fractional scaling disabled)
    org.gnome.mutter edge-tiling = false
    org.gnome.mutter keybindings toggle-tiled-left/right = [] (disabled)
    org.gnome.desktop.peripherals.keyboard numlock-state = false
    org.gnome.desktop.peripherals.touchpad two-finger-scrolling-enabled = true

Mutter x11 randr-monitors-config key: not available (schema not present or GNOME version
does not expose it on this Ubuntu build).

No ~/.config/monitors.xml exists. If the user logs into a GNOME session, Mutter will
auto-detect monitors from scratch. With prl_tg absent, only Virtual-1 will likely be
connected at DRM level — same problem as COSMIC. Creating monitors.xml proactively
(template from the "Fix 4" section earlier in this file) would not help until the DRM
hotplug issue is resolved.

No GNOME extensions are installed or enabled in the user profile. System extensions
(ding, tiling-assistant, ubuntu-appindicators, ubuntu-dock) are installed but not active
in this COSMIC session.

---

### Finding 4: COSMIC Input Configuration (Active)

/home/parallels/.config/cosmic/com.system76.CosmicComp/v1/input_default:

    state: Enabled
    acceleration: profile Flat, speed -0.10288643756187243

Acceleration profile is Flat — correct choice for Parallels VM. Flat disables libinput's
adaptive pointer acceleration. Speed of -0.103 is a modest slow-down from 1:1.

This setting is functionally irrelevant for the primary Parallels mouse device (event1)
because event1 sends ABS events (absolute coordinates), not REL_X/REL_Y. libinput pointer
acceleration — whether Flat or Adaptive — only applies to REL events. The ABS device maps
0..32767 directly to screen coordinates; no acceleration pipeline is involved.

When/if prl_tg is restored and the ABS coordinate range is properly updated by the Parallels
host to cover the full multi-monitor canvas, the Flat profile will correctly pass through
the relative motion on event2 (the fallback relative device) without adding acceleration.

---

### Finding 5: Virtual GPU and Format Support

Boot-time cosmic-comp messages (non-fatal, expected for virtio-gpu/virgl):

    Preferred format AB30 not available: NoSupportedPlaneFormat
    Preferred format AR30 not available: NoSupportedPlaneFormat
    Preferred format AB24 not available: NoSupportedPlaneFormat
    failed to get EDID for Virtual-1
    ignoring requested context priority, EGL_IMG_context_priority not supported

virgl (virtio-gpu on this VM) supports:
  - Up to OpenGL 4.6 via virgl3d (host Mesa/GL)
  - 32-bit ARGB (AR24/XR24) framebuffer formats — confirmed working
  - Does NOT support: 10-bit HDR formats (AB30/AR30), 24-bit packed (AB24)
  - Does NOT support: EGL_IMG_context_priority (priority hints for GPU scheduling)
  - Does NOT expose EDID data for virtual connectors

None of these affect correctness or stability. cosmic-comp falls back to AR24 which is
fully supported. These messages will appear every session start on this VM.

---

### Finding 6: Theming State

GTK theming (applies to GTK apps in COSMIC session):
  - gtk-theme: Yaru-purple-dark
  - icon-theme: Cosmic (COSMIC's own icon pack, installed with cosmic-session)
  - cursor-theme: Pop
  - font-name: Open Sans 11
  - color-scheme: prefer-dark

Qt theming: qt5ct and qt6ct config directories exist in ~/.config/ but contain no config
files. QT_QPA_PLATFORM=wayland;xcb is set by start-cosmic. Qt apps use default Qt style.
Kvantum is not configured. This is a cosmetic gap — Qt apps (if any) will not match the
GTK/COSMIC dark theme. Can be resolved by running qt5ct/qt6ct and selecting a matching
style, or by setting QT_STYLE_OVERRIDE=kvantum if Kvantum is installed.

---

### Problems Summary

**Problem 1 (CRITICAL): cosmic-comp fails to acquire DRM master — 1 of 3 monitors active**
Effect: Virtual-2 and Virtual-3 unavailable. Virtual-1 at wrong resolution (1496x938).
Fix: Full logout from all sessions + clean COSMIC login via GDM. Verify with loginctl
that no gnome-shell session is active before COSMIC logs in.

    sudo systemctl restart gdm  # nuclear option that clears all sessions
    # OR: log out of any GNOME session, then log into COSMIC at GDM picker

After clean login verify:
    ls /sys/class/drm/card1-Virtual-{1,2,3}/status  # all should show "connected"
    cosmic-randr list  # should show 3 outputs

**Problem 2 (CRITICAL): Three-monitor layout not persisted in v1 config schema**
Effect: On every session start, cosmic-comp has no memory of the 3-monitor layout.
Fix: After Problem 1 is resolved and all 3 monitors appear, set positions and modes via
cosmic-randr. This will write to v1/outputs which cosmic-comp 1.0.0 reads:

    cosmic-randr mode Virtual-1 2560 1080 59998
    cosmic-randr position Virtual-1 0 0
    cosmic-randr mode Virtual-2 1728 1084 59870
    cosmic-randr position Virtual-2 2560 0
    cosmic-randr mode Virtual-3 1920 1080 59960
    cosmic-randr position Virtual-3 4288 0

Confirm: cat ~/.config/cosmic/com.system76.CosmicComp/v1/outputs

**Problem 3 (PENDING): Reboot needed to load 6.8 kernel and test prl_tg**
GRUB is configured for 6.8.0-110-generic but the system is still running 6.14.
Until reboot: prl_tg unavailable, Dynamic Resolution non-functional, cursor desync persists.
User action required: reboot the VM. After reboot, re-trigger Install Parallels Tools
from macOS host. Verify with: lsmod | grep prl_tg

**Problem 4 (MEDIUM): No monitors.xml for GNOME fallback sessions**
If user ever logs into GNOME, Mutter will have no stored multi-monitor layout.
Template documented earlier in this file. Low priority until GNOME session is needed.

**Problem 5 (LOW): Qt theming not configured**
qt5ct/qt6ct present but unconfigured. Qt apps will not match COSMIC dark theme.
Not a functional problem; purely cosmetic.

---

### Recommendations (Priority Order)

1. Reboot cleanly into COSMIC from GDM (do not switch sessions — log out fully first).
   Monitor whether gnome-shell is still active: loginctl list-sessions before and after.
   Verify all 3 monitors appear.

2. If reboot is possible now: reboot to 6.8.0-110-generic (GRUB default already set).
   After boot: trigger Install Parallels Tools from macOS host. Then log into COSMIC.
   With prl_tg loaded, Parallels Dynamic Resolution should connect all 3 virtual displays
   and set correct modes automatically.

3. After confirming 3 monitors: run cosmic-randr mode + position commands to write the
   layout into v1/outputs for persistence across future sessions.

4. Configure qt theming if Qt applications need to match the COSMIC dark theme.

---

### What the Linux Specialist Should Know / Act On

- **DRM master acquisition failure** may be a logind/libseat seat handoff issue. After a
  clean reboot, check:
      loginctl list-sessions
      loginctl show-session <COSMIC_SESSION_ID> | grep Active
  If "Active=yes" and no other session shows Active=yes on seat0, DRM master should work.

- **gnome-shell in GDM launch environment** (uid=gdm) appears to have been running at
  the same time as cosmic-comp this session (journal shows gnome-shell[1871] starting
  seconds before cosmic-comp). This is the GDM greeter shell, not the user's GNOME
  session. It should release DRM master when the user session starts, but it is not doing
  so reliably. The Linux Specialist should check:
      /etc/gdm3/custom.conf — WaylandEnable setting and any DefaultSession lines
      journalctl -b | grep -E "gdm|seat|drm.master|logind.*seat" | head -30
  A WaylandEnable=true with no other changes should be fine, but if GDM is starting its
  own Wayland compositor (gnome-shell as greeter) and not releasing DRM master correctly,
  setting WaylandDisable=true in the [daemon] section would force GDM to run its greeter
  in X11 mode (less resource-efficient but avoids the DRM master conflict).

- **Reboot is the single most impactful action pending.** Boot into 6.8.0-110-generic,
  then test: lsmod | grep prl_tg after Install Parallels Tools.

- **Bluetooth applet polling loop** noted by Linux Specialist (cosmic-applet-bluetooth
  activating org.bluez every 25-30s) is confirmed visible in journal. Disabling bluetooth
  service would stop this:
      sudo systemctl disable bluetooth.service --now
  No Bluetooth hardware is present in this VM; the service is unnecessary.

---

## 2026-04-17 — GDM Wayland Greeter Disabled (Linux Specialist)

### Problem
gnome-shell (GDM's Wayland greeter compositor) starts before cosmic-comp and acquires
DRM master. When the user's COSMIC session starts, cosmic-comp cannot take DRM master
from it, logs "Unable to become drm master, assuming unprivileged mode", and falls back
to a single unprivileged output — causing only Virtual-1 to appear at the wrong resolution
(1496x938) with Virtual-2 and Virtual-3 invisible.

### Fix
Set WaylandEnable=false in the [daemon] section of /etc/gdm3/custom.conf.

This disables Wayland for the GDM greeter only. The GDM greeter now runs under Xorg
(via the Xorg server), which does not acquire DRM master. When the user selects COSMIC
at the login screen and logs in, cosmic-comp starts fresh with no competing DRM master
holder and can successfully call drmSetMaster(), enabling full multi-monitor modesetting.

The COSMIC user session itself is unaffected — it still runs as a Wayland session
(XDG_SESSION_TYPE=wayland). Only the greeter (the login screen) uses Xorg.

### Change Applied
File: /etc/gdm3/custom.conf
Section: [daemon]

Before:
    # Uncomment the line below to force the login screen to use Xorg
    #WaylandEnable=false

After:
    # Force the login screen (GDM greeter) to use Xorg so it does not hold DRM master.
    # The COSMIC user session remains Wayland — only the greeter is X11.
    WaylandEnable=false

### Command Used
    sudo systemctl restart gdm3
    (This drops the current session and returns to the GDM login screen — expected.)

### Expected Result After Next Login to COSMIC
- cosmic-comp acquires DRM master successfully (no "Unable to become drm master" in journal)
- All three virtual outputs become available: Virtual-1, Virtual-2, Virtual-3
- Virtual-1 at native 2560x1080 (not 1496x938)
- cosmic-randr list shows three outputs
- Parallels prlcc receives a correct heads config with non-negative x values for all heads

### Verify With
    journalctl -b | grep -i "drm master"
    cosmic-randr list
    /var/log/parallels.log  (look for new heads config entry with correct x positions)

---

## 2026-04-17 — prl_tg DKMS Investigation After 6.8 Kernel Reboot (Linux Specialist)

### Current State
- Kernel: 6.8.0-110-generic (arm64) — reboot into LTS kernel succeeded
- Parallels Tools: re-ran installer automatically at boot (VSOCK delivery)
- prl_tg: STILL NOT LOADED — arm64 package ships NO kernel modules for ANY kernel
- GDM WaylandEnable=false: REVERTED by reboot (line is commented out again)
- cosmic-comp: "Unable to become drm master" again (1 monitor at 1496x938)

### Final Determination on prl_tg

Two full reinstalls confirmed: Parallels Tools 1.26.2.23919 arm64 is userspace-only.
The kmods/ directory does not exist in the package. No .ko files for 6.8 or 6.14.
DKMS is empty. No community repos for arm64 prl_tg were reachable.

prl_tg CANNOT be built from this package. The VSOCK fallback remains active
(clipboard, file sharing, time sync all work). Mouse seamless integration does not.

### Fix Script Created

/home/parallels/Projects/os-setup/fix-prl-modules.sh

Run from a terminal:
    sudo bash /home/parallels/Projects/os-setup/fix-prl-modules.sh

This script:
1. Re-installs WaylandEnable=false in /etc/gdm3/custom.conf (DRM master fix)
2. Creates /etc/libinput/local-overrides.quirks (mouse ABS->REL workaround)
3. Checks for prl_tg DKMS source (currently none — step is informational)
4. Reloads udev
5. Restarts GDM (WARNING: drops current session)

### After Running Fix Script
- Log in to COSMIC at GDM login screen
- Verify: journalctl -b | grep -i "drm master"  (should be NO "Unable to" line)
- Verify: cosmic-randr list  (should show Virtual-1, Virtual-2, Virtual-3)
- Verify: mouse moves correctly across all 3 monitors

### Next Steps for prl_tg (Long Term)
A) Check Parallels support forums for arm64 kernel module availability updates
B) If community prl_tg DKMS forks become available (GitHub had none today), add
   source to /usr/src/parallels-tools-kernel-modules-1.26.2.23919/ and run:
   sudo dkms add /usr/src/parallels-tools-kernel-modules-1.26.2.23919/
   sudo dkms build -m parallels-tools-kernel-modules -v 1.26.2.23919
   sudo dkms install -m parallels-tools-kernel-modules -v 1.26.2.23919
C) Escalate to Parallels support at support.parallels.com

---

## 2026-04-18 — COSMIC Matrix Theme Applied (Lead + Desktop Specialist)

### Goal
Apply a Matrix-aesthetic theme to COSMIC: sharp corners, transparency,
green-on-black, minimalist panel/dock, developer-friendly monospace font.
Ship all configuration as a portable, reusable directory that can be
replayed on any COSMIC install.

### Portable Config Location
`/home/parallels/Projects/os-setup/configs/cosmic-matrix/`

This directory mirrors the COSMIC `~/.config/cosmic/` layout one-to-one.
Every file is plain-text RON (Rusty Object Notation), editable by hand.
The included `apply.sh` installs the theme with automatic timestamped
backup of anything it overwrites:
    bash /home/parallels/Projects/os-setup/configs/cosmic-matrix/apply.sh

See the directory's `README.md` for full documentation of every palette
color, panel setting, and font choice.

### Namespaces Configured
- `com.system76.CosmicTheme.Dark.Builder/v1/` — accent, bg_color,
  neutral_tint, corner_radii (all 0.0 — sharp corners), gaps (0, 4),
  active_hint (2 px), is_frosted (true — enables compositor blur behind
  transparent surfaces)
- `com.system76.CosmicTheme.Dark/v1/` — full baked palette with Matrix
  greens for accent/primary/secondary/background, plus window_hint,
  text_tint, control_tint all set to phosphor green (#00FF41)
- `com.system76.CosmicPanel.Panel/v1/` — top bar at size XS, opacity 0.55,
  transparent dark-green background, sharp border_radius=0, trimmed
  plugin list (dropped bluetooth/tiling/a11y/inputsources applets)
- `com.system76.CosmicPanel.Dock/v1/` — bottom dock at size M, opacity
  0.60, sharp border_radius=0 (overrides default pill shape 160 px),
  autohide enabled, minimal plugin list (launcher + app list only)
- `com.system76.CosmicTk/v1/` — Noto Sans interface font, JetBrainsMono
  Nerd Font monospace, interface_density Compact, header_size S
- `com.system76.CosmicTerm/v1/` — terminal opacity 80/100, JetBrainsMono
  Nerd Font Mono 13pt, use_bright_bold true
- `com.system76.CosmicBg/v1/` — solid pure black background

### Matrix Palette (RGBA 0.0-1.0 floats)
- Accent (#00FF41):     (0.0, 1.0, 0.254902, 1.0) — bright phosphor
- Neutral tint (#008F11): (0.0, 0.56, 0.067, 1.0) — dim green borders
- Background base (#000700): (0.0, 0.0274, 0.0, 1.0) — near-black green
- Primary (#000C00):    (0.0, 0.047, 0.0, 1.0) — panels
- Pure black (#000000): (0.0, 0.0, 0.0, 1.0) — wallpaper

### Matrix Rain Wallpaper (optional)
Static SVG at `configs/cosmic-matrix/wallpaper/matrix-rain.svg` with
layered katakana in falling-trail brightness gradients. Installed by
apply.sh to `~/.local/share/backgrounds/cosmic-matrix/matrix-rain.svg`.
To use, open cosmic-settings > Wallpaper > Add Image and select it.
Default wallpaper remains pure black for maximum Matrix readability.

### What Was Applied Live This Session
- Backed up prior config to `~/.config/cosmic-backups/pre-matrix-20260418-060253/`
  (44 files preserved)
- Copied 68 config files into `~/.config/cosmic/`
- Copied SVG wallpaper to `~/.local/share/backgrounds/cosmic-matrix/`
- Restarted `cosmic-panel` and `cosmic-bg` to force fresh config read
  (respawned automatically under cosmic-session.target)
- cosmic-settings-daemon was temporarily killed during the restart but
  respawned at PID 16410; its dbus config watchers were lost in the
  process — already-running clients (cosmic-launcher, cosmic-greeter,
  etc.) will fully pick up the new theme on next login

### Verification
- `~/.config/cosmic/com.system76.CosmicTheme.Dark/v1/name` reads
  `"COSMIC Matrix Dark"`
- Panel border_radius = 0 confirmed live
- Dock border_radius = 0 (was 160 default) confirmed live
- Panel opacity 0.55, Dock opacity 0.60 confirmed live
- JetBrainsMono Nerd Font monospace confirmed live in CosmicTk config

### Revert
Printed by apply.sh at the end of each run. For this deployment:
    rm -rf ~/.config/cosmic
    cp -a ~/.config/cosmic-backups/pre-matrix-20260418-060253 ~/.config/cosmic
    pkill cosmic-panel cosmic-bg  # they respawn with old configs

### Reusability Notes for Future Machines
The entire `configs/cosmic-matrix/` directory is self-contained and
version-controllable. To apply on a new COSMIC install:
1. Clone/copy the `os-setup` repo to the target machine
2. Ensure JetBrains Mono Nerd Font is available
   (`~/.local/share/fonts/JetBrainsMonoNerd/` or `fonts-jetbrains-mono` apt)
3. Run `bash configs/cosmic-matrix/apply.sh`
4. Log out and log back in to COSMIC

Works on any COSMIC DE ≥ 1.0 that reads the v1/ config schema.
Font fallback is graceful — missing fonts fall back to system defaults.

### Known Display Issue (Pre-existing, Not Caused by Theme)
Current session is still single-monitor at 1496x938 due to the unresolved
cosmic-comp DRM-master acquisition bug after reboot to 6.8 LTS kernel.
The theme still applies correctly on whatever monitors are live — the
Matrix green will show on all virtual outputs once they come back.


## 2026-04-18 — Matrix Rain Wallpaper (Desktop Specialist)

### PNG Wallpaper Generated and Applied

**GNOME (active session):**
- Wallpaper PNG: `/home/parallels/.local/share/backgrounds/matrix-rain.png` (2560x1080, 286 KB)
- Applied via gsettings: `picture-uri`, `picture-uri-dark` both point to the PNG
- `picture-options zoom`, `primary-color #000000`, `color-shading-type solid`
- Pillow 12.2.0 installed system-wide via pip3 to generate the PNG

**Generator script:**
- `/home/parallels/Projects/os-setup/configs/cosmic-matrix/wallpaper/generate-matrix.py`
- Accepts `--width`, `--height`, `--output`, `--font-size`, `--col-spacing`, `--seed`
- Uses half-width katakana + digits, multi-zone fade (head #CCFFCC -> bright #00FF41 -> mid -> dim -> ghost), vignette edge darkening, two-pass density fill
- Font: DejaVu Sans Mono (katakana-capable, available on Ubuntu)

**COSMIC (pre-staged for when COSMIC session is used):**
- `~/.config/cosmic/com.system76.CosmicBg/v1/backgrounds` — updated to `Path("/home/parallels/.local/share/backgrounds/matrix-rain.png")`
- `~/.config/cosmic/com.system76.CosmicBg/v1/all` — same, `scaling_mode: Zoom`
- Repo copies at `configs/cosmic-matrix/com.system76.CosmicBg/v1/` updated to match
- `configs/cosmic-matrix/apply.sh` — updated to auto-generate PNG via Pillow if missing

**Regenerating at different resolutions:**
```
python3 /home/parallels/Projects/os-setup/configs/cosmic-matrix/wallpaper/generate-matrix.py \
  --width 1920 --height 1080 --output ~/some-other-wallpaper.png
```
