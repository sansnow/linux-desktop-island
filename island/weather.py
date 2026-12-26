"""Resolve a user-entered place and return a compact MET Norway forecast."""
import json
import sys
from datetime import datetime
from urllib.request import Request, urlopen
from urllib.parse import urlencode
from zoneinfo import ZoneInfo


def fetch(base, **params):
    req = Request(base + "?" + urlencode(params), headers={
        "User-Agent": "PicoIsland/1.0 github.com/sansnow/linux-desktop-island"})
    with urlopen(req, timeout=9) as response:
        return json.load(response)


def resolve(place):
    if isinstance(place, str):
        matches = fetch("https://geocoding-api.open-meteo.com/v1/search", name=place, count=1)
        item = matches["results"][0]
        place = dict(name=item["name"], lat=round(item["latitude"], 3),
                     lon=round(item["longitude"], 3), timezone=item["timezone"])
    return place


def forecast(place):
    place = resolve(place)
    weather = fetch("https://api.met.no/weatherapi/locationforecast/2.0/compact",
                    lat=place["lat"], lon=place["lon"])
    zone = ZoneInfo(place["timezone"])
    hours = []
    for row in weather["properties"]["timeseries"][:24]:
        data = row["data"]
        current = data["instant"]["details"]
        symbol = data["next_1_hours"]["summary"]["symbol_code"]
        hours.append(dict(time=datetime.fromisoformat(row["time"]).astimezone(zone).strftime("%H:%M"),
                          temp=current["air_temperature"], wind=current["wind_speed"], symbol=symbol))
    return dict(place=place, hours=hours)


if __name__ == "__main__":
    try:
        query = json.loads(sys.argv[1])
        place = resolve(query)
        if isinstance(query, str):
            # Save the chosen coordinates even if the forecast server is down.
            print(json.dumps({"selected": place}), flush=True)
        print(json.dumps(forecast(place)))
    except (KeyError, IndexError, ValueError, OSError, TypeError):
        print('{"error":"Check city or connection"}')
