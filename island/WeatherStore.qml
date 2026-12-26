import QtCore
import Quickshell
import Quickshell.Io

// Keep requests alive when the weather tile closes or moves between pages.
Process {
    id: store
    required property var cfg
    property Settings saved: Settings {
        location: StandardPaths.writableLocation(StandardPaths.GenericConfigLocation) + "/pico-island/weather.ini"
        // Seed from installations that kept location inside a shell-specific path.
        property string city: store.cfg.city
        property string cities: store.cfg.cities
    }
    readonly property string city: saved.city
    readonly property var places: {
        try {
            const rows = JSON.parse(saved.cities || "[]");
            return Array.isArray(rows) ? rows.filter(p => p?.name && p.timezone) : [];
        } catch (_) {
            return [];
        }
    }
    property var cache: ({})
    readonly property var record: cache[city]
    property string error: ""
    signal selected()

    function remember(place) {
        const recent = [place, ...places.filter(p => p.name !== place.name)].slice(0, 6);
        saved.cities = JSON.stringify(recent);
        saved.city = place.name;
        saved.sync();
        selected();
    }

    function refresh(place = places.find(p => p.name === city) || city, force = false) {
        if (!place || running)
            return;
        error = "";
        if (typeof place === "object") {
            if (place.name !== city)
                remember(place);
            if (!force && Date.now() - (cache[place.name]?.updated || 0) < 1200000)
                return;
        }
        command = ["/usr/bin/python3", "-B", Quickshell.shellPath("weather.py"), JSON.stringify(place)];
        running = true;
    }

    stdout: SplitParser {
        onRead: line => {
            const result = JSON.parse(line);
            if (result.selected) {
                store.remember(result.selected);
                return;
            }
            if (!result.hours?.length) {
                store.error = result.error || "Forecast unavailable";
                return;
            }
            result.updated = Date.now();
            const next = {};
            for (const place of store.places)
                if (store.cache[place.name])
                    next[place.name] = store.cache[place.name];
            next[result.place.name] = result;
            store.cache = next;
        }
    }
}
