"""The map grid every map of a pack shares: plain longitude/latitude, one pixel the same size in degrees
everywhere. Pixel (i, j) covers a small box; its centre is at lon[i], lat[j]. Row 0 is the north edge."""
import numpy as np

EARTH_RADIUS_M = 6371008.8


class Grid:
    def __init__(self, west: float, east: float, north: float, south: float, width: int):
        self.west, self.east, self.north, self.south = west, east, north, south
        self.width = width
        self.height = round(width * (north - south) / (east - west))
        self.lon = west + (np.arange(self.width) + 0.5) * (east - west) / self.width
        self.lat = north - (np.arange(self.height) + 0.5) * (north - south) / self.height

    @property
    def shape(self):
        return (self.height, self.width)

    def coarser(self, by: int) -> "Grid":
        """The same ground with `by` of this grid's pixels to each pixel, each way."""
        return Grid(self.west, self.east, self.north, self.south, self.width // by)

    def pixel_metres(self):
        """(north-south size, east-west size per row) of a pixel on the ground, in metres."""
        ns = np.radians((self.north - self.south) / self.height) * EARTH_RADIUS_M
        ew = np.radians((self.east - self.west) / self.width) * EARTH_RADIUS_M * np.cos(np.radians(self.lat))
        return ns, ew

    def columns_of(self, lon):
        """Fractional pixel column of each longitude (pixel centres are at whole numbers)."""
        return (np.asarray(lon) - self.west) / (self.east - self.west) * self.width - 0.5

    def rows_of(self, lat):
        return (self.north - np.asarray(lat)) / (self.north - self.south) * self.height - 0.5

    def holds(self, lon: float, lat: float) -> bool:
        return self.west < lon < self.east and self.south < lat < self.north

    def touches(self, box) -> bool:
        """Whether a (west, south, east, north) box reaches into the map."""
        west, south, east, north = box
        return east > self.west and west < self.east and north > self.south and south < self.north
