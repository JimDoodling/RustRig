"""The map grid every Australia map shares: plain longitude/latitude, one pixel the same size in degrees
everywhere. Pixel (i, j) covers a small box; its centre is at lon_of(i), lat_of(j). Row 0 is the north edge."""
import numpy as np

WEST, EAST = 112.0, 154.0
NORTH, SOUTH = -10.0, -44.0
EARTH_RADIUS_M = 6371008.8


class Grid:
    def __init__(self, width: int):
        self.width = width
        self.height = round(width * (NORTH - SOUTH) / (EAST - WEST))
        self.lon = WEST + (np.arange(self.width) + 0.5) * (EAST - WEST) / self.width
        self.lat = NORTH - (np.arange(self.height) + 0.5) * (NORTH - SOUTH) / self.height

    @property
    def shape(self):
        return (self.height, self.width)

    def pixel_metres(self):
        """(north-south size, east-west size per row) of a pixel on the ground, in metres."""
        ns = np.radians((NORTH - SOUTH) / self.height) * EARTH_RADIUS_M
        ew = np.radians((EAST - WEST) / self.width) * EARTH_RADIUS_M * np.cos(np.radians(self.lat))
        return ns, ew

    def columns_of(self, lon):
        """Fractional pixel column of each longitude (pixel centres are at whole numbers)."""
        return (np.asarray(lon) - WEST) / (EAST - WEST) * self.width - 0.5

    def rows_of(self, lat):
        return (NORTH - np.asarray(lat)) / (NORTH - SOUTH) * self.height - 0.5
