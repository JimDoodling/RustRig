"""Named places for the map, from Natural Earth "populated places" (public domain, naturalearthdata.com)."""
import io
import os
import struct
import urllib.request
import zipfile

from grid import EAST, NORTH, SOUTH, WEST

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


def load(work: str) -> list[dict]:
    """Every place inside the map, biggest first: name, lon, lat, people, rank (0 = shown from furthest out)."""
    path = os.path.join(work, "ne", "places.zip")
    if not os.path.exists(path):
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with urllib.request.urlopen(URL, timeout=120) as reply, open(path, "wb") as out:
            out.write(reply.read())
    with zipfile.ZipFile(path) as archive:
        table = archive.read(TABLE)
    places = []
    for row in _rows(table):
        lon, lat = float(row["longitude"]), float(row["latitude"])
        if WEST < lon < EAST and SOUTH < lat < NORTH and row["adm0name"] == "Australia":
            places.append({"name": row["name"], "lon": round(lon, 4), "lat": round(lat, 4),
                           "people": int(float(row["pop_max"])), "rank": int(row["scalerank"])})
    places.sort(key=lambda place: -place["people"])
    return places
