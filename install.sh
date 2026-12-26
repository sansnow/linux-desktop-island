#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
data="${XDG_DATA_HOME:-$HOME/.local/share}"
app="$data/pico-island"
launcher="$HOME/.local/bin/pico-island"
entry="$data/applications/pico-island.desktop"
login="${XDG_CONFIG_HOME:-$HOME/.config}/autostart/pico-island.desktop"
autostart=keep
start=yes
remove=no
for option in "$@"; do
    case "$option" in
        --autostart) autostart=yes ;;
        --no-autostart) autostart=no ;;
        --no-start) start=no ;;
        --uninstall) remove=yes ;;
        *) echo 'Usage: ./install.sh [--autostart|--no-autostart] [--no-start] [--uninstall]' >&2; exit 2 ;;
    esac
done
if [[ -e "$app" && ! -f "$app/.pico-install" ]]; then
    echo "Existing unmanaged directory: $app" >&2
    exit 1
fi
if [[ "$remove" == yes ]]; then
    [[ -f "$app/.pico-install" ]] || { echo "Pico Island is not installed."; exit 0; }
    quickshell -p "$app" ipc call island quit >/dev/null 2>&1 || true
    rm -f -- "$launcher" "$entry" "$login"
    rm -f -- "$app"/*.qml "$app"/*.py "$app"/{codex.png,LICENSE,README.md,.pico-install}
    rmdir "$app" 2>/dev/null || true
    echo "Removed Pico Island. Personal settings and scratchpad retained."
    exit 0
fi
if ! command -v quickshell >/dev/null; then
    echo 'Install Quickshell 0.3.2 or newer first. See the Fedora instructions in README.md.' >&2
    exit 1
fi
if ! /usr/bin/python3 -c 'import psutil, dbus' 2>/dev/null; then
    echo 'Fedora dependencies missing. Run sudo dnf install python3-psutil python3-dbus' >&2
    exit 1
fi
if [[ "$start" == yes && -z "${WAYLAND_DISPLAY:-}" ]]; then
    echo 'Run this from Plasma Wayland or install with --no-start.' >&2
    exit 1
fi
if [[ -f "$app/.pico-install" ]]; then
    quickshell -p "$app" ipc call island quit >/dev/null 2>&1 || true
fi
install -d "$app" "$(dirname "$launcher")" "$(dirname "$entry")"
touch "$app/.pico-install"
install -m644 island/*.qml island/*.py island/codex.png LICENSE README.md "$app/"
install -m755 pico-island "$launcher"
cat > "$entry" <<DESKTOP
[Desktop Entry]
Type=Application
Name=Pico Island
Comment=Open or close the dynamic island
Icon=preferences-desktop-activities
Exec="$launcher"
Terminal=false
Categories=Utility;
Keywords=Dynamic Island;Mixer;Timer;Music;Weather;Calendar;Resources;
StartupNotify=false
DESKTOP
if [[ "$autostart" == yes ]]; then
    mkdir -p "$(dirname "$login")"
    sed '/^Exec=/s/$/ start/' "$entry" > "$login"
elif [[ "$autostart" == no ]]; then
    rm -f "$login"
fi
if [[ "$start" == yes ]]; then "$launcher" start; fi
echo "Installed Pico Island in $app. Click the black capsule at the top of your screen."
