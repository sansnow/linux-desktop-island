# Pico Island for KDE Plasma

A native Fedora KDE Wayland island with paired activities inspired by [Glyph](https://tryglyph.app/). This is an independent Linux implementation. Tested on Fedora 45, Plasma 6.8.4 and Quickshell 0.3.2. Uses KWin layer shell, PipeWire, MPRIS and PowerDevil. Other recent Plasma Wayland installations with the same QML modules may work. X11 and GNOME are unsupported.

## Install

From a Plasma Wayland terminal in this folder, run `./install.sh`. The installer checks dependencies, copies the app to your user data directory and launches it. Re-run to update. Use `./install.sh --autostart` to start at login, `./install.sh --no-autostart` to undo that, or `./install.sh --uninstall` to stop and remove it. Notes and settings survive removal. To try it without installing, run `quickshell -p island`.

For a fresh Fedora KDE system, install Quickshell 0.3.2 and the supporting packages if missing. Check your enabled repositories first. If Quickshell is unavailable, one option is the third-party [avengemedia/quickshell COPR](https://copr.fedorainfracloud.org/coprs/avengemedia/quickshell/). Review it before enabling with `sudo dnf copr enable avengemedia/quickshell`.

```sh
sudo dnf install quickshell python3-psutil python3-dbus qt6-qtmultimedia powerdevil plasma-workspace libnotify qt6-qttools python3-pyside6 iproute spectacle korganizer xdg-utils kde-cli-tools
./install.sh
```

KDE shortcuts use Spectacle, Klipper, KRunner, KOrganizer, Discover and Plasma System Monitor. Install the corresponding desktop apps if you removed them. The PowerDevil and notification model imports depend on Plasma's internal QML API.

## Use

* Hover or click at the top center. Move away to close. Open again to resume the same page, including synced lyrics or a resource detail. The island hides while the foreground window is fullscreen on its monitor. Right-click for Keep Open, Explore, Resources, Settings and Quit. Turn off hover in Settings to use a click or a downward trackpad scroll over the closed notch. Adjust the delay and height in Activities.
* Drag the speaker and sun sliders in the header for volume and brightness. Click the speaker to mute. Over the closed island, scroll for volume or hold Shift and scroll for brightness on the first display reported by Plasma.
* Hover over the expanded battery ring for status, watts and the available time estimate. Fast drain turns the ring amber or orange. Red signals a critical level or ten minutes or less remaining. Charging, charge hold and full states have distinct badges.
* Start on Music and Calendar. Swipe horizontally, drag across a page or click the dots to change pairs. Use the split-panel button to edit up to eight saved pages. Choose Music on the left and Full-width music on the right for a single player. Choose up to five header shortcuts. Select a closed-notch activity to move it to the front. The first two active items are shown.
* Use the player name to switch sources or follow the active MPRIS player automatically. Click the cover for the full player and queue. The closed island shows the synced line between its indicators and falls back to the title and artist during gaps or when timing is unavailable. The speech bubble opens the scrolling lyrics view. Select a timed line to seek if your player supports it.
* Lyrics come from a local UTF-8 .lrc sidecar, player metadata or [LRCLIB](https://lrclib.net/docs). Enhanced LRC word timestamps are supported. Online lookup is on by default for recognized music apps. For other streaming players such as browsers, open the lyrics view to request a lookup. Searches send song title, artist and, when needed, album and duration. Local file tracks stay offline. Disable **Online lyrics · LRCLIB** in Settings for local and embedded lyrics only. Up to eight results are cached in memory. Middle-click the notch to play or pause and scroll the closed notch to change volume.
* Select Hr, Min or Sec, then drag or scroll the dial. The three dots open seven presets and Named Pomodoro. Press Start or Enter to begin a named session. Its name stays with the countdown through pauses and breaks. Stopwatch runs until reset. Sessions end when the app quits.
* Drop files, text or links on the island. The File Shelf holds them in memory until quit. Drag out, double-click to save a copy, or use Share to compose an email in the default client. Removing a tile leaves the original intact.
* Weather uses the city you enter. Open-Meteo resolves city names and [MET Norway](https://www.met.no/en) provides forecasts for those coordinates. The selected location and six recent cities are saved in `$XDG_CONFIG_HOME/pico-island/weather.ini` (normally `~/.config/pico-island/weather.ini`). Choose a city from the title, click the temperature for the next 24 hours’ range and wind, or click the attribution to switch units.
* Agent Lens is opt-in. It summarizes 14 days of local Codex and Claude Code logs, including project names. Refresh to rescan. Status is inferred from recent events. Limits and context are only shown when logs supply them. When enabled, the closed island follows recent local session logs. Hover over the agent badge for last-request tokens and estimated Codex context usage, or click to open Agent Lens. The dot is blue while working, amber during a tool call, green when done and red when stopped. Hover for the active session count when several are running. The newest active session takes priority. Done and Stopped linger for ten seconds. Sessions without a recognized event for three minutes age out, so a long silent operation can disappear until the next event. Disable access in Settings. Mirror opens the camera only after Start mirror.
* Explore retains the original Pico utilities including Mixer, AI Agents, Downloads and Scratchpad. Ctrl+T creates a pad, Ctrl+W closes one and Ctrl+Shift+T reopens the most recently closed pad. Read previews Markdown. The first pad uses scratchpad.txt and the others use tabs.json.
* Calendar switches between week and month. Enable KDE events to use Plasma’s PIM calendar plugin and its configured calendars. Recent captures shows files in Screenshots under Pictures and Screencasts under Videos. Spectacle handles capture.
* AI Agents reads local Codex and Claude Code logs only on Load usage. Watch asks you to share a source through Plasma and then select a region. It compares frames in memory and stops after notifying you of a change. Stop watching ends the capture early. Watch needs PySide6 and a working screen sharing portal.
* Clipboard loads Klipper text history on demand. Select a card to copy it, then paste normally. Tools → Clean copied URL removes common tracking parameters from a copied web link. Notifications requires opt-in and watches new notifications only while its page is open. Camera requires a separate Start Camera click. Leaving the page stops the preview.
* The application menu entry is **Pico Island**. Bind `~/.local/bin/pico-island` to a shortcut in KDE settings to toggle it. Use `~/.local/bin/pico-island open deck`, `open resources`, `open shelf`, `open lens`, `open weather`, `open controls`, `open mixer`, `open explore`, `start` or `stop` from a terminal. Settings and notes are under `${XDG_STATE_HOME:-~/.local/state}/quickshell/by-shell/` in the directory for the installed shell.

## Live system views

Click the pulse icon to open Resources. Choose CPU, Memory, Energy, Disk or Network. Pin a reading to keep the sampler active in the closed notch while that reading is visible. The info button opens detailed measurements. Memory estimates separate kernel slab and compressed zram from the remaining used memory. Process disk rates count readable Linux storage I/O counters. Energy rankings show CPU activity because Linux does not provide reliable per-app watts here.

Open Explore → System or run `~/.local/bin/pico-island system`. Click any of the seven cards for its history and readings. Hover over a graph to inspect a sample. Scroll down for more rows and app activity. Back or Escape returns to the cards. Open the tray icon or use `~/.local/bin/pico-island panel` for the separate ten-tab dashboard.

For direct shortcuts use `~/.local/bin/pico-island metric cpu`. The other names are gpu, memory, battery, network, disk and power. The sampler runs while a monitoring view or pinned reading is visible and retains up to 120 samples per session, roughly one per second. It only inspects processes and connections for the corresponding details. Temperatures refresh every three seconds. New GPU clients and TCP owners can take four seconds to be discovered, followed by a sample interval to measure activity.

* CPU activity per process can exceed 100% across cores. Memory ranks resident sizes, which can include shared pages. Pressure uses Linux PSI.
* GPU uses hardware busy counters where available. Intel RC6 active time estimates time outside deep sleep, which can exceed rendering utilization. GPU app totals use visible DRM engine counters.
* The Battery card shows charging status and the estimated time to full or time left on battery. It uses UPower’s estimate, falling back to stored energy and current wattage. Battery readings depend on firmware. Power is battery charge or discharge wattage. The activity list uses CPU time. Missing sensors show a dash or are omitted.
* Network totals exclude loopback. App rankings include accessible TCP sockets from `ss`. Disk capacity covers the home volume. Transfer rates cover physical disks. For dual traces the primary line shows download or read and orange shows upload or write.

## Scope and verification

The paired layout follows the [Glyph demo](https://tryglyph.app/) with Qt easing, original vectors and Linux fonts. The additional tools derive from [Vorssaint](https://github.com/vorssaint/vorssaint-utils). The attached notch is the default. Disable Attach to top edge to use the floating capsule. Plasma retains its lock screen, on-screen displays and global shortcut settings. There is no macOS setup wizard. The agent page shows local activity estimates without remote quotas. MPRIS players determine whether track metadata, position, queue, artwork and seek controls are available. Synced lyric coverage varies by recording. KDE integrations depend on installed applications and permissions.

Run `tests/smoke.sh` inside a Plasma Wayland session with QtTest QML and desktop-file-utils installed. It uses an isolated install and simulated clicks, substitutes disposable clipboard and download data, and leaves camera capture off. Run `python3 -B -m unittest discover -s tests` for helper and collector tests.

## License

GPL-3.0-or-later, see LICENSE. Based on Vorssaint source copyright © 2026 Vorssaint, revision 21781eed37f3344795974cf7c8a3cfc9eccc7e5a. This independent Linux adaptation replaces SwiftUI, AppKit and macOS services with QML and local Linux helpers. It uses a separate name and no upstream logos or signing identity.
