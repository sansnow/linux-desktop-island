# Pico Island for KDE Plasma

A native Wayland adaptation of the [Vorssaint Dynamic Island](https://github.com/vorssaint/vorssaint-utils/tree/21781eed37f3344795974cf7c8a3cfc9eccc7e5a/Sources/Vorssaint/UI/Notch) for Fedora KDE. Tested on Fedora 45, Plasma 6.8.4 and Quickshell 0.3.2. Uses KWin layer shell, PipeWire, MPRIS and PowerDevil. Other recent Plasma Wayland installations with the same QML modules may work. X11 and GNOME are unsupported.

## Install

From a Plasma Wayland terminal in this folder, run `./install.sh`. The installer checks dependencies, copies the app to your user data directory and launches it. Re-run to update. Use `./install.sh --autostart` to start at login, `./install.sh --no-autostart` to undo that, or `./install.sh --uninstall` to stop and remove it. Notes and settings survive removal. To try it without installing, run `quickshell -p island`.

For a fresh Fedora KDE system, install Quickshell 0.3.2 and the supporting packages if missing. Check your enabled repositories first. If Quickshell is unavailable, one option is the third-party [avengemedia/quickshell COPR](https://copr.fedorainfracloud.org/coprs/avengemedia/quickshell/). Review it before enabling with `sudo dnf copr enable avengemedia/quickshell`.

```sh
sudo dnf install quickshell python3-psutil python3-dbus qt6-qtmultimedia powerdevil plasma-workspace libnotify qt6-qttools python3-pyside6 iproute spectacle korganizer
./install.sh
```

KDE shortcuts use Spectacle, Klipper, KRunner, KOrganizer, Discover and Plasma System Monitor. Install the corresponding desktop apps if you removed them. The PowerDevil and notification model imports depend on Plasma's internal QML API.

## Use

* Click the plain black capsule at the top center. Right-click for Explore, Keep Open, Settings, Collapse or Quit. Escape dismisses a page. The gear controls hover opening, closing on pointer exit, active media, animations, offset and attached shape.
* The five circles around an open island are Explore and Timer on the left, Settings and Mixer on the right, and Music below. Search in Explore, use arrow keys and Enter, or press a tile's Ctrl+Alt shortcut with the island focused. Select Controls to return home.
* Scroll the capsule to change system volume. Middle-click for play/pause. Hover over the small cover for the title. The media app controls the metadata, artwork and supported actions. The moving bars are decorative. Audio output and microphone levels come directly from PipeWire. App faders can boost up to 150%. The settings button inside Mixer opens KDE's routing controls.
* Drag or scroll the orange minute ruler and select Start. In Pomodoro, enter an optional session name and press Enter or Start. The name stays beside the countdown through pauses and breaks. You can rename it while running. The name stays in memory until you quit. The timer, stopwatch and four-session Pomodoro run while the island is running. Keep Awake inhibits idle while the widget runs. Quitting ends active sessions.
* Drop local files onto the island to park references until quit. Clearing the shelf leaves the originals intact. Downloads shows the XDG downloads directory. Scratchpad stores Markdown locally. Ctrl+T creates a pad, Ctrl+W closes one and Ctrl+Shift+T reopens the last closed pad while the app is running. Read previews the formatting. The first pad uses scratchpad.txt and the others use tabs.json.
* Calendar switches between week and month. Enable KDE events to use Plasma’s PIM calendar plugin and its configured calendars. Recent captures shows files in Screenshots under Pictures and Screencasts under Videos. Spectacle handles capture.
* AI Agents reads local Codex and Claude Code logs only on Load usage. Watch asks you to share a source through Plasma and then select a region. It compares frames in memory and stops after notifying you of a change. Stop watching ends the capture early. Watch needs PySide6 and a working screen sharing portal.
* Clipboard loads Klipper text history on demand. Select a card to copy it, then paste normally. Tools → Clean copied URL removes common tracking parameters from a copied web link. Notifications requires opt-in and watches new notifications only while its page is open. Camera requires a separate Start Camera click. Leaving the page stops the preview.
* The application menu entry is **Pico Island**. Bind `~/.local/bin/pico-island` to a shortcut in KDE settings to toggle it. Use `~/.local/bin/pico-island open controls`, `open mixer`, `open explore`, `start` or `stop` from a terminal. Settings and notes are under `${XDG_STATE_HOME:-~/.local/state}/quickshell/by-shell/` in the directory for the installed shell.

## Live system views

Open Explore → System or run `~/.local/bin/pico-island system`. Click any of the seven cards for its history and readings. Hover over a graph to inspect a sample. Scroll down for more rows and app activity. Back or Escape returns to the cards. Open the tray icon or use `~/.local/bin/pico-island panel` for the separate ten-tab dashboard.

For direct shortcuts use `~/.local/bin/pico-island metric cpu`. The other names are gpu, memory, battery, network, disk and power. The sampler runs while a monitoring view is visible and retains up to 120 samples per session, roughly one per second. It only inspects processes and connections for the corresponding details. Temperatures refresh every three seconds. New GPU clients and TCP owners can take four seconds to be discovered, followed by a sample interval to measure activity.

* CPU activity per process can exceed 100% across cores. Memory ranks resident sizes, which can include shared pages. Pressure uses Linux PSI.
* GPU uses hardware busy counters where available. Intel RC6 active time estimates time outside deep sleep, which can exceed rendering utilization. GPU app totals use visible DRM engine counters.
* The Battery card shows charging status and the estimated time to full or time left on battery. It uses UPower’s estimate, falling back to stored energy and current wattage. Battery readings depend on firmware. Power is battery charge or discharge wattage. The activity list uses CPU time. Missing sensors show a dash or are omitted.
* Network totals exclude loopback. App rankings include accessible TCP sockets from `ss`. Disk capacity covers the home volume. Transfer rates cover physical disks. For dual traces the primary line shows download or read and orange shows upload or write.

## Scope and verification

Layout follows the [interactive demo](https://vorssaint.com/) and upstream Swift sources with Qt easing, original vectors and Linux fonts. The attached notch is the default. Disable Attach to top edge to use the floating capsule. Plasma retains its lock screen, on-screen displays and global shortcut settings. There is no macOS setup wizard. The agent page shows local activity estimates without remote quotas. MPRIS players determine whether lyrics, queue, artwork and seek controls are available. KDE integrations depend on installed applications and permissions.

Run `tests/smoke.sh` inside a Plasma Wayland session with QtTest QML and desktop-file-utils installed. It uses an isolated install and simulated clicks, substitutes disposable clipboard and download data, and leaves camera capture off. Run `python3 -B -m unittest discover -s tests` for helper and collector tests.

## License

GPL-3.0-or-later, see LICENSE. Based on Vorssaint source copyright © 2026 Vorssaint, revision 21781eed37f3344795974cf7c8a3cfc9eccc7e5a. This independent Linux adaptation replaces SwiftUI, AppKit and macOS services with QML and local Linux helpers. It uses a separate name and no upstream logos or signing identity.
