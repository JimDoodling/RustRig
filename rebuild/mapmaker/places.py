"""Named places for the map, from Natural Earth "populated places" (public domain, naturalearthdata.com)."""
import io
import os
import struct
import urllib.request
import zipfile

from grid import Grid

URL = "https://naturalearth.s3.amazonaws.com/10m_cultural/ne_10m_populated_places_simple.zip"
TABLE = "ne_10m_populated_places_simple.dbf"


def _rows(dbf: bytes):
    """Rows of a dBase table as dictionaries of text."""
    count, header_size, row_size = struct.unpack("<IHH", dbf[4:12])
    fields = []
    at = 32
    while dbf[at] != 0x0D:
        name = dbf[at:at + 11].split(b"\0")[0].decode("ascii")
        fields.append((name, dbf[at + 16]))
        at += 32
    for n in range(count):
        row = dbf[header_size + n * row_size:header_size + (n + 1) * row_size]
        at = 1
        out = {}
        for name, length in fields:
            out[name] = row[at:at + length].decode("utf-8", "replace").strip()
            at += length
        yield out


def rows(grid: Grid, work: str, countries: set) -> list[dict]:
    """Natural Earth's own row for every place inside the map that is in one of `countries` (ISO codes),
    biggest first."""
    path = os.path.join(work, "ne", "places.zip")
    if not os.path.exists(path):
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with urllib.request.urlopen(URL, timeout=120) as reply, open(path, "wb") as out:
            out.write(reply.read())
    with zipfile.ZipFile(path) as archive:
        table = archive.read(TABLE)
    inside = [row for row in _rows(table)
              if grid.holds(float(row["longitude"]), float(row["latitude"])) and row["iso_a2"] in countries]
    inside.sort(key=lambda row: -int(float(row["pop_max"])))
    return inside


def listed(row: dict) -> dict:
    """A place as the map lists it: name, lon, lat, people, rank (0 = shown from furthest out)."""
    return {"name": row["name"], "lon": round(float(row["longitude"]), 4), "lat": round(float(row["latitude"]), 4),
            "people": int(float(row["pop_max"])), "rank": int(row["scalerank"])}
