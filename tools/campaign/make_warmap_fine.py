#!/usr/bin/env python3
"""THE WAR MAP UP CLOSE (docs/war_map_zoom.md): a finer land for the drawn war map, shown once it is zoomed in past
WarMap.FINE_AT, in tiles so only what is on screen is built. Natural Earth 1:10m (public domain,
naturalearthdata.com), cut to campaign/warmap.json's "bounds" and into TILE-degree tiles:

    curl -sSfL -O https://raw.githubusercontent.com/nvkelso/natural-earth-vector/master/geojson/ne_10m_land.geojson
    curl -sSfL -O https://raw.githubusercontent.com/nvkelso/natural-earth-vector/master/geojson/ne_10m_minor_islands.geojson
    curl -sSfL -O https://raw.githubusercontent.com/nvkelso/natural-earth-vector/master/geojson/ne_10m_lakes.geojson
    curl -sSfL -O https://raw.githubusercontent.com/nvkelso/natural-earth-vector/master/geojson/ne_10m_rivers_lake_centerlines.geojson
    python3 tools/campaign/make_warmap_fine.py <dir with those four files>

Needs shapely 2.1+ (pip install shapely). Everything is in MAP UNITS (x = lon, y = -lat * y_scale, as
WarMapData.to_map), rounded to 1/200 of a unit, so the game reads it without converting:
{"tile": T, "tiles": {"ix,iy": {"fill": [[flat points, flat triangle indices], ...],   the land (holes cut, triangulated)
                                "coast": [flat polyline, ...],                         the real coasts (not the tile's cuts)
                                "ripple": [[ring 0..2, flat polyline], ...],           the engraved lines out to sea
                                "lakes": [[flat points, flat indices], ...], "lake_edge": [...],
                                "rivers": [[rank, flat polyline], ...]}}}
A tile's key is floor(x / T), floor(y / T)."""
import gzip, json, math, os, struct, sys
from shapely.geometry import shape, box, Polygon, MultiPolygon, LineString, MultiLineString, GeometryCollection
from shapely.ops import unary_union
from shapely import transform as _tf
from shapely import constrained_delaunay_triangles

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
TILE = 10.0          # map units (degrees across; y in y_scale'd degrees)
TOL = 0.02           # simplification (map units, ~2 km)
MIN_AREA = 0.0015    # smaller islands left out (square map units)
RIPPLES = [0.3, 0.65, 1.05]     # as WarMap.RIPPLES
RIVER_RANK = 6       # Natural Earth's scalerank: rivers up to this (bigger = more, smaller rivers)
Q = 100.0            # rounding: 1/Q of a unit


def polys(g):
    if g.is_empty:
        return []
    if isinstance(g, Polygon):
        return [g]
    if isinstance(g, (MultiPolygon, GeometryCollection)):
        return [p for q in g.geoms for p in polys(q)]
    return []


def lines(g):
    if g.is_empty:
        return []
    if isinstance(g, LineString):
        return [g]
    if isinstance(g, (MultiLineString, GeometryCollection)):
        return [l for q in g.geoms for l in lines(q)]
    return []


def r(v):
    return round(v * Q) / Q


def flat(coords):
    return [r(v) for xy in coords for v in xy]


def tri(p):
    """[flat points, flat indices] of a polygon (holes and all), triangulated with its edges kept."""
    pts, idx, out = {}, [], []
    t = constrained_delaunay_triangles(p)
    for tr in t.geoms:
        c = list(tr.exterior.coords)[:3]
        for xy in c:
            k = (r(xy[0]), r(xy[1]))
            if k not in pts:
                pts[k] = len(out)
                out.append(k)
            idx.append(pts[k])
    return [[v for xy in out for v in xy], idx]


def main():
    src = sys.argv[1]
    wm = json.load(open(os.path.join(ROOT, "campaign/warmap.json"), encoding="utf-8"))
    ys = float(wm.get("projection", {}).get("y_scale", 1.0))
    b = wm["bounds"]
    view = box(b[0] - 2, b[1] - 2, b[2] + 2, b[3] + 2)

    def load(name, kind):
        out = []
        for f in json.load(open(os.path.join(src, name), encoding="utf-8"))["features"]:
            g = shape(f["geometry"])
            g = g.buffer(0) if kind == "poly" else g
            g = g.intersection(view)
            if not g.is_empty:
                out.append((f["properties"], _tf(g, lambda c: c * [1.0, -ys])))
        return out

    land = [g for _, g in load("ne_10m_land.geojson", "poly") + load("ne_10m_minor_islands.geojson", "poly")]
    land = unary_union([p for g in land for p in polys(g) if p.area >= MIN_AREA]).simplify(TOL, preserve_topology=True)
    land = unary_union([p for p in polys(land) if p.area >= MIN_AREA])
    lakes = unary_union([p for _, g in load("ne_10m_lakes.geojson", "poly") for p in polys(g) if p.area >= MIN_AREA * 2])
    lakes = lakes.simplify(TOL, preserve_topology=True)
    rivers = [(int(pr.get("scalerank", 9)), g.simplify(TOL)) for pr, g in load("ne_10m_rivers_lake_centerlines.geojson", "line")
              if int(pr.get("scalerank", 9)) <= RIVER_RANK]
    print("land %d polygons, lakes, %d rivers" % (len(polys(land)), len(rivers)))
    coast = land.boundary
    x0, y0, x1, y1 = land.bounds
    tiles = {}
    for ix in range(int(math.floor(x0 / TILE)), int(math.floor(x1 / TILE)) + 1):
        for iy in range(int(math.floor((y0 - 2) / TILE)), int(math.floor((y1 + 2) / TILE)) + 1):
            tb = box(ix * TILE, iy * TILE, (ix + 1) * TILE, (iy + 1) * TILE)
            t = {}
            fill = [tri(p) for p in polys(land.intersection(tb)) if p.area > 1e-6]
            if fill:
                t["fill"] = fill
            cl = [flat(l.coords) for l in lines(coast.intersection(tb)) if len(l.coords) >= 2]
            if cl:
                t["coast"] = cl
            # (the ripples tile by tile: the land near the tile buffered, cut back to it; the whole world at once
            # needs gigabytes)
            near = land.intersection(tb.buffer(RIPPLES[-1] + 0.2))
            rp = []
            if not near.is_empty:
                for i, d in enumerate(RIPPLES):
                    rg = near.buffer(d, quad_segs=4).simplify(TOL * 2).boundary
                    rp += [[i, flat(l.coords)] for l in lines(rg.intersection(tb)) if len(l.coords) >= 2]
            if rp:
                t["ripple"] = rp
            lk = [p for p in polys(lakes.intersection(tb)) if p.area > 1e-6]
            if lk:
                t["lakes"] = [tri(p) for p in lk]
                t["lake_edge"] = [flat(l.coords) for l in lines(lakes.boundary.intersection(tb)) if len(l.coords) >= 2]
            rv = [[rk, flat(l.coords)] for rk, g in rivers for l in lines(g.intersection(tb)) if len(l.coords) >= 2]
            if rv:
                t["rivers"] = rv
            if t:
                tiles["%d,%d" % (ix, iy)] = t
    write(tiles)


KINDS = {"fill": 0, "coast": 1, "ripple": 2, "lakes": 3, "lake_edge": 4, "rivers": 5}


def write(tiles):
    """The binary file (docs/war_map_zoom.md "The file"): "WMF1", the tile size (float), the scale Q (float), the
    tile count (u32); an index of (ix i16, iy i16, offset u32, packed bytes u32, raw bytes u32); then each tile's
    blob, gzip'd. A blob is items: kind u8, sub u8 (ripple ring / river rank), points u16, indices u16 (fills only),
    the points as int16 steps in 1/Q units from the tile's corner (the first) or the point before, the indices u16."""
    blobs = []
    for key, t in sorted(tiles.items()):
        ix, iy = (int(v) for v in key.split(","))
        ox, oy = ix * TILE, iy * TILE
        b = bytearray()
        for kind, items in t.items():
            for it in items:
                if kind in ("fill", "lakes"):
                    sub, pts, idx = 0, it[0], it[1]
                elif kind in ("ripple", "rivers"):
                    sub, pts, idx = it[0], it[1], None
                else:
                    sub, pts, idx = 0, it, None
                n = len(pts) // 2
                assert n < 65536 and (idx is None or len(idx) < 65536), (key, kind, n)
                b += struct.pack("<BBH", KINDS[kind], sub, n)
                if idx is not None:
                    b += struct.pack("<H", len(idx))
                px, py = round(ox * Q), round(oy * Q)
                for k in range(n):
                    x, y = round(pts[2 * k] * Q), round(pts[2 * k + 1] * Q)
                    b += struct.pack("<hh", x - px, y - py)
                    px, py = x, y
                if idx is not None:
                    b += struct.pack("<%dH" % len(idx), *idx)
        blobs.append((ix, iy, gzip.compress(bytes(b), 9, mtime=0), len(b)))
    head = b"WMF1" + struct.pack("<ffI", TILE, Q, len(blobs))
    off = len(head) + len(blobs) * 16
    index, body = bytearray(), bytearray()
    for ix, iy, z, raw in blobs:
        index += struct.pack("<hhIII", ix, iy, off + len(body), len(z), raw)
        body += z
    dst = os.path.join(ROOT, "campaign/warmap_land_fine.bin")
    with open(dst, "wb") as fh:
        fh.write(head + index + body)
    print("%s: %d tiles, %d KB (raw %d KB)" % (dst, len(blobs), os.path.getsize(dst) // 1024, sum(b[3] for b in blobs) // 1024))


if __name__ == "__main__":
    main()
