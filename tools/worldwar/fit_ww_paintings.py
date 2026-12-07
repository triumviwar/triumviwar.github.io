#!/usr/bin/env python3
"""THE WORLD WAR's REGIONS ON THE PAINTED WORLD (docs/ww_fit.md; owner 2026-12-06: "The territories are not well placed,
are they? It looks like it's escaping from the map").

The World War map shows a painted world sheet per side (the King's painted_world.jpg, the Clockmaker's
painted_brass_world.jpg, the Naturalist's painted_chart_world.jpg). Those paintings follow the real coasts only
roughly, so the regions (real geography: campaign/worldwar/regions.json) are fitted onto each sheet here, offline:

  1. THE KING'S SHEET: its land is found by colour (the land is green / ochre, the sea pale), a two-hemisphere
     projection is fitted to it (lon0, lat0, scale, centre per hemisphere: best overlap of the real coasts with the
     painted land), then the remaining mismatch is taken out by dense optical flow between the real land (drawn
     through the fit) and the painted land, a few smoothed passes (Farneback): every point of the real world now
     lands on the same coast, cape or strait of the painting.
  2. THE OTHER TWO SHEETS are restyled copies of the King's with their own geometry (circles moved, Italy stubbier,
     Africa larger...), fitted the same way from the King's fit; only their land is found differently: the
     Naturalist's chart by flooding the sea from the rim of each disc up to the inked coasts (the land is engraved
     on the same paper as the sea), the Clockmaker's brass by GrabCut seeded with the real land drawn through the
     first fit (its raised land is lighter than the sea, but only just). Both are held near that first fit (a sea
     the flood could not reach is sea where the real world has sea; the first fit's land, a little shrunk, is land).
  3. THE REGIONS: each region's real shape is drawn through that mapping, then SNAPPED to the painted land of its
     sheet: painted land next to a region (within REACH px) joins the nearest region, a region's part that lies on
     painted sea is cut away (the King's sheet only: the others' land is read less surely); the town is moved
     onto its region's land if it fell into the sea. The result is a polygon per region in
     the sheet's pixels.

Writes campaign/worldwar/painted_regions.json: per sheet prefix ("", "brass_", "chart_") the regions ("at", "shape")
and a "fit" (WarMapData.painted_px's format: a quadratic per hemisphere + landmark residuals spread by inverse
distance) for anything else placed by lon/lat (WWMap.to_map).

    python3 tools/worldwar/fit_ww_paintings.py [--check outdir]

Needs numpy, opencv-python, scipy, shapely.
"""
import json, os, sys
import numpy as np
import cv2
from scipy.optimize import minimize
from scipy.ndimage import distance_transform_edt
from shapely.geometry import Polygon, MultiPolygon

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
ART = ROOT + "/campaign/warmap_art/painted_%sworld.jpg"
OUT = ROOT + "/campaign/worldwar/painted_regions.json"
HEMI = -25.0          # west of it: the left circle
K = 2                 # the regions are traced at twice the sheet's size
REACH = 14            # painted land this far (sheet px) from a region joins it (the King's sheet)
SKIN_REACH = 6        # the other sheets (their land is read less surely)
SKIN_FLOW = (30, 24, 20)   # the other sheets' flow passes: smoothed harder

# lon0, lat0, a (radial bend), sx, sy, tx, ty, rotation: the King's projection from a first run of the overlap fit
KING_P0 = [[-95.5, 0.0, 0.0, 273.6, 229.2, 420.9, 546.5, 0.0], [76.7, 0.0, -0.0024, 216.8, 212.2, 1165.5, 544.0, 0.0]]
# per sheet: the two map discs (centre x, y, radius inside the ring) and how far its discs sit from the King's (dy)
SHEETS = {"": {"discs": [(420, 512, 325), (1117, 512, 325)], "dy": 0},
          "brass_": {"discs": [(420, 502, 322), (1120, 502, 322)], "dy": -9},
          "chart_": {"discs": [(420, 491, 318), (1120, 491, 318)], "dy": -20}}


# ------------------------------------------------------------------ geography

def load_geo():
    land = json.load(open(ROOT + "/campaign/worldwar/land.json"))["land"]
    rings = [np.array(f[:len(f) // 2 * 2], float).reshape(-1, 2) for f in land]
    regions = json.load(open(ROOT + "/campaign/worldwar/regions.json"))["regions"]
    return rings, regions


def is_west(pts):
    return (pts[:, 0] < HEMI).mean() >= 0.5


def proj(P, ll):
    """A generalised azimuthal projection round (lon0, lat0): r = c (1 + a c^2), scaled, turned and moved."""
    lon0, lat0, a, sx, sy, tx, ty, rot = P
    lam = np.radians(ll[:, 0] - lon0)
    phi = np.radians(ll[:, 1])
    p0 = np.radians(lat0)
    cosc = np.sin(p0) * np.sin(phi) + np.cos(p0) * np.cos(phi) * np.cos(lam)
    c = np.arccos(np.clip(cosc, -1, 1))
    az = np.arctan2(np.cos(phi) * np.sin(lam), np.cos(p0) * np.sin(phi) - np.sin(p0) * np.cos(phi) * np.cos(lam))
    r = c * (1 + a * c * c)
    x, y = r * np.sin(az), -r * np.cos(az)
    cr, sr = np.cos(rot), np.sin(rot)
    return np.stack([tx + sx * (cr * x - sr * y), ty + sy * (sr * x + cr * y)], 1)


# ------------------------------------------------------------------ the King's painted land

def king_land(discs=SHEETS[""]["discs"]):
    a = cv2.imread(ART % "")
    h = cv2.cvtColor(a, cv2.COLOR_BGR2HSV)
    hb = cv2.GaussianBlur(h, (5, 5), 0)
    m = ((hb[..., 1] > 75) & (hb[..., 0] < 75)).astype(np.uint8)      # land is green / ochre, the sea pale or blue
    disc = np.zeros_like(m)
    for (x, y, r) in discs:
        cv2.circle(disc, (x, y), r, 1, -1)
    m &= disc
    m = cv2.morphologyEx(m, cv2.MORPH_OPEN, np.ones((5, 5), np.uint8))
    n, lab, st, _ = cv2.connectedComponentsWithStats(m)
    keep = np.zeros(n, bool)
    for i in range(1, n):
        if st[i, 4] < 40:
            continue
        ys, xs = np.nonzero(lab[st[i, 1]:st[i, 1] + st[i, 3], st[i, 0]:st[i, 0] + st[i, 2]] == i)
        _, (w, hh), _ = cv2.minAreaRect(np.stack([xs, ys], 1).astype(np.float32))
        if st[i, 4] / max(w, hh, 1) < 5.5:          # the gold lines of the grid (long and thin) are not land
            continue
        keep[i] = True
    m = keep[lab].astype(np.uint8)
    inv = (1 - m).astype(np.uint8)                  # snow peaks inside the land are land (white), lakes and seas not
    n, lab, st, _ = cv2.connectedComponentsWithStats(inv)
    val = h[..., 2].astype(float)
    sat = h[..., 1].astype(float)
    for i in range(1, n):
        if st[i, 4] < 1500:
            sel = lab == i
            if st[i, 4] < 60 or val[sel].mean() > 205:     # (the painted water is grey-blue and darker)
                m[sel] = 1
    return m


def render(pts_list, shape):
    m = np.zeros(shape, np.uint8)
    for p in pts_list:
        cv2.fillPoly(m, [np.round(p * 4).astype(np.int32)], 1, shift=2)
    return m


def fit_projection(rings, B, P0s, discs):
    Bb = cv2.GaussianBlur(B.astype(np.float32), (0, 0), 4)
    out = []
    for west, P0, (dx, dy, dr) in ((True, P0s[0], discs[0]), (False, P0s[1], discs[1])):
        hm = np.zeros(B.shape, np.float32)
        cv2.circle(hm, (dx, dy), dr, 1, -1)
        Bh = Bb * hm
        rs = [r for r in rings if is_west(r) == west]
        sc = np.array([2, 2, 0.01, 4, 4, 2, 2, 0.01])

        def cost(q):
            P = np.array(P0) + q * sc
            A = cv2.GaussianBlur(render([proj(P, r) for r in rs], B.shape).astype(np.float32), (0, 0), 4)
            return -(A * Bh).sum() / np.sqrt((A * A).sum() * (Bh * Bh).sum() + 1e-9)
        r = minimize(cost, np.zeros(8), method="Powell", options={"maxiter": 3000, "xtol": 1e-3})
        P = (np.array(P0) + r.x * sc).tolist()
        print("  projection %s: overlap %.3f" % ("west" if west else "east", -r.fun))
        out.append(P)
    return out


def sample(F, pts):
    h, w = F.shape[:2]
    x = np.clip(pts[:, 0], 0, w - 1.001).astype(np.float32).reshape(-1, 1)
    y = np.clip(pts[:, 1], 0, h - 1.001).astype(np.float32).reshape(-1, 1)
    return cv2.remap(F, x, y, cv2.INTER_LINEAR).reshape(-1, 2)


def fit_flows(rings, base, B, sig=(14, 10, 8, 6, 5, 4)):
    Bu = cv2.GaussianBlur(B.astype(np.float32) * 255, (0, 0), 2).astype(np.uint8)
    cur = [base(r, is_west(r)) for r in rings]
    flows = []
    for s in sig:
        A = render(cur, B.shape)
        Au = cv2.GaussianBlur(A.astype(np.float32) * 255, (0, 0), 2).astype(np.uint8)
        F = cv2.calcOpticalFlowFarneback(Au, Bu, None, 0.5, 5, 31, 5, 7, 1.5, cv2.OPTFLOW_FARNEBACK_GAUSSIAN)
        F = cv2.GaussianBlur(F, (0, 0), s)
        flows.append(F)
        cur = [c + sample(F, c) for c in cur]
    A = render(cur, B.shape)
    print("  coasts on the painted land (IoU): %.3f" % ((A & B).sum() / max(1, (A | B).sum())))
    return flows


class Proj:
    def __init__(self, P):
        self.P = P

    def __call__(self, ll, west):
        return proj(self.P[0] if west else self.P[1], ll)


class SkinBase:
    """Another sheet's first guess: the King's whole fit (its capes and straits: the sheets are restyled copies of the
    King's) moved by how that sheet's own projection differs from the King's."""
    def __init__(self, king, Pk, Ps):
        self.king, self.pk, self.ps = king, Proj(Pk), Proj(Ps)

    def __call__(self, ll, west):
        return self.king(ll, west) + self.ps(ll, west) - self.pk(ll, west)


class SheetMap:
    def __init__(self, base, flows):
        self.base, self.flows = base, flows

    def __call__(self, ll, west=None):
        ll = np.asarray(ll, float).reshape(-1, 2)
        p = self.base(ll, is_west(ll) if west is None else west)
        for F in self.flows:
            p = p + sample(F, p)
        return p


# ------------------------------------------------------------------ the regions on a sheet

def snap_regions(regions, M, land, sea_cut=True, reach=REACH):
    """Each region's polygons and town on the sheet, snapped to its painted land (land: a 0/1 mask, sheet size)."""
    h, w = land.shape
    H, W = h * K, w * K
    L = np.zeros((H, W), np.int32)
    mapped = {}
    for i, r in enumerate(regions, 1):
        parts = []
        for flat in r["shape"]:
            ll = np.array(flat, float).reshape(-1, 2)
            parts.append(M(ll, is_west(ll)))
        mapped[r["id"]] = parts
        for p in parts:
            cv2.fillPoly(L, [np.round(p * K * 4).astype(np.int32)], i, shift=2)
    B = cv2.resize(land.astype(np.float32), (W, H), interpolation=cv2.INTER_LINEAR) > 0.5
    # painted land within REACH of a region: the nearest region's
    d, idx = distance_transform_edt(L == 0, return_indices=True)
    near = L[idx[0], idx[1]]
    grow = B & (L == 0) & (d <= reach * K)
    out = L.copy()
    out[grow] = near[grow]
    if sea_cut:
        # a region's part on the painted sea goes, but never the whole region (a tiny island the painting skipped)
        inner = distance_transform_edt(L > 0)
        cut = (~B) & (out > 0) & (inner > 0)
        out[cut] = 0
    res = {}
    for i, r in enumerate(regions, 1):
        m = (out == i).astype(np.uint8)
        if m.sum() < 30 * K * K:       # (the painting has no land for it: keep the mapped shape)
            m = (L == i).astype(np.uint8)
        m = (cv2.GaussianBlur(m.astype(np.float32), (0, 0), 1.3) > 0.5).astype(np.uint8)    # (no pixel steps)
        polys = []
        cs, _ = cv2.findContours(m, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
        areas = sorted((cv2.contourArea(c) for c in cs), reverse=True)
        for c in cs:
            a = cv2.contourArea(c)
            if a < 12 * K * K and a < areas[0]:
                continue
            c = cv2.approxPolyDP(c, 0.9, True).reshape(-1, 2).astype(float) / K
            if len(c) < 3:
                continue
            pg = Polygon(c).buffer(0.3, join_style=2)       # (closes the half-pixel seam between neighbours)
            if not pg.is_valid:
                pg = pg.buffer(0)
            pg = pg.simplify(0.25)
            for g in (pg.geoms if isinstance(pg, MultiPolygon) else [pg]):
                if g.area > 2:
                    polys.append(np.array(g.exterior.coords)[:-1])
        if not polys:                   # (nothing left of it: its mapped shape)
            polys = [p for p in mapped[r["id"]] if len(p) >= 3]
        # the town: where the real one maps, moved onto the region's land (3 px in) if it fell into the sea
        town = M(np.array([r["at"]], float))[0]
        allp = np.concatenate(polys) * K
        x0, y0 = np.floor(allp.min(0)).astype(int) - 4
        x1, y1 = np.ceil(allp.max(0)).astype(int) + 4
        mm = np.zeros((y1 - y0, x1 - x0), np.uint8)
        for p in polys:
            cv2.fillPoly(mm, [np.round((p * K - [x0, y0]) * 4).astype(np.int32)], 1, shift=2)
        dd = distance_transform_edt(mm)
        need = min(3 * K, dd.max() * 0.5)
        tx, ty = int(round(town[0] * K)) - x0, int(round(town[1] * K)) - y0
        if not (0 <= tx < mm.shape[1] and 0 <= ty < mm.shape[0] and dd[ty, tx] >= need):
            ys, xs = np.nonzero(dd >= need)
            j = np.argmin((xs - tx) ** 2 + (ys - ty) ** 2)
            town = np.array([xs[j] + x0, ys[j] + y0], float) / K
        res[r["id"]] = {"at": [round(float(town[0]), 1), round(float(town[1]), 1)],
                        "shape": [[round(float(v), 1) for v in p.reshape(-1)] for p in polys]}
    return res


# ------------------------------------------------------------------ the lon/lat fit (WarMapData.painted_px's format)

def feats(lon, lat):
    return np.stack([np.ones_like(lon), lon, lat, lon * lon, lon * lat, lat * lat], 1)


def painted_fit(M, rings, regions):
    """A quadratic per hemisphere + residuals at anchor points (the towns and points along the coasts)."""
    out = {"hemi": HEMI}
    for side in ("west", "east"):
        pts = []
        for r in regions:
            ll = np.array(r["at"], float)
            if (ll[0] < HEMI) == (side == "west"):
                pts.append(ll)
        for r in rings:
            if is_west(r) == (side == "west") and len(r) > 30:
                pts.extend(r[::max(1, len(r) // 12)])
        ll = np.array(pts)
        # thin them: one anchor per 2 degrees
        key = {}
        for p in ll:
            key.setdefault((round(p[0] / 2), round(p[1] / 2)), p)
        ll = np.array(list(key.values()))
        xy = M(ll, side == "west")
        A = feats(ll[:, 0], ll[:, 1])
        cx = np.linalg.lstsq(A, xy[:, 0], rcond=None)[0]
        cy = np.linalg.lstsq(A, xy[:, 1], rcond=None)[0]
        res = xy - np.stack([A @ cx, A @ cy], 1)
        out[side] = [[float(v) for v in cx], [float(v) for v in cy],
                     [[round(float(a), 2), round(float(b), 2), round(float(c), 2), round(float(d), 2)]
                      for (a, b), (c, d) in zip(ll, res)]]
    return out


# ------------------------------------------------------------------ main

def chart_rough(discs, k=0.8, close=5, prior=None):
    """The Naturalist's chart: the sea flooded from the rim of each disc up to the inked coasts."""
    a = cv2.imread(ART % "chart_", 0).astype(np.float32)
    dark = (a < cv2.GaussianBlur(a, (0, 0), 25) * k).astype(np.uint8)
    line = cv2.morphologyEx(dark, cv2.MORPH_OPEN, cv2.getStructuringElement(cv2.MORPH_RECT, (41, 1)))
    dark[cv2.dilate(line, np.ones((3, 1), np.uint8)) > 0] = 0       # (the equator is no coast)
    dark = cv2.morphologyEx(dark, cv2.MORPH_OPEN, np.ones((2, 2), np.uint8))
    dark = cv2.dilate(dark, np.ones((close, close), np.uint8))
    disc = np.zeros(a.shape, np.uint8)
    for (x, y, r) in discs:
        cv2.circle(disc, (x, y), r, 1, -1)
    free = ((1 - dark) & disc).astype(np.uint8)
    n, lab, st, _ = cv2.connectedComponentsWithStats(free, connectivity=4)
    sea = np.zeros(n, bool)
    for (x, y, r) in discs:
        for t in np.linspace(0, 2 * np.pi, 180, endpoint=False):
            j = lab[int(y + (r - 4) * np.sin(t)), int(x + (r - 4) * np.cos(t))]
            sea[j] = j > 0
    if prior is not None:                   # an inland sea the flood could not reach: sea where the world has sea
        for j in range(1, n):
            if st[j, 4] > 60 and prior[lab == j].mean() < 0.25:
                sea[j] = True
    s = cv2.dilate((sea[lab] & (free > 0)).astype(np.uint8), np.ones((close, close), np.uint8))
    land = (disc & (1 - s)).astype(np.uint8)
    return cv2.morphologyEx(land, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))


def brass_rough(discs):
    """The Clockmaker's brass: the raised land is a little lighter than the sea round it."""
    h = cv2.cvtColor(cv2.imread(ART % "brass_"), cv2.COLOR_BGR2HSV).astype(np.float32)
    r = cv2.GaussianBlur(h[..., 2], (0, 0), 3) / cv2.GaussianBlur(h[..., 2], (0, 0), 60)
    m = (r > 1.04).astype(np.uint8)
    disc = np.zeros(m.shape, np.uint8)
    for (x, y, rr) in discs:
        cv2.circle(disc, (x, y), rr, 1, -1)
    return cv2.morphologyEx(m & disc, cv2.MORPH_OPEN, np.ones((5, 5), np.uint8))


def brass_cut(discs, prior, band=9):
    img = cv2.imread(ART % "brass_")
    m = np.full(prior.shape, cv2.GC_PR_BGD, np.uint8)
    m[prior > 0] = cv2.GC_PR_FGD
    m[cv2.erode(prior, np.ones((band, band), np.uint8)) > 0] = cv2.GC_FGD
    m[cv2.dilate(prior, np.ones((band, band), np.uint8)) == 0] = cv2.GC_BGD
    disc = np.zeros(prior.shape, np.uint8)
    for (x, y, r) in discs:
        cv2.circle(disc, (x, y), r, 1, -1)
    m[disc == 0] = cv2.GC_BGD
    cv2.grabCut(img, m, None, np.zeros((1, 65)), np.zeros((1, 65)), 5, cv2.GC_INIT_WITH_MASK)
    return ((m == cv2.GC_FGD) | (m == cv2.GC_PR_FGD)).astype(np.uint8)


def held(land, prior):
    """A sheet's land held near the first fit: its land a little shrunk is land, land far from it is not."""
    land = land | cv2.erode(prior, np.ones((7, 7), np.uint8))
    return land & cv2.dilate(prior, np.ones((21, 21), np.uint8))


def fit_sheet(pre, rings, king=None, king_P=None):
    sh = SHEETS[pre]
    discs = sh["discs"]
    if pre == "":
        B = king_land(discs)
        P = fit_projection(rings, B, KING_P0, discs)
        base = Proj(P)
        flows = fit_flows(rings, base, B)
    else:
        P0 = [list(p) for p in king_P]
        for p in P0:
            p[6] += sh["dy"]
        rough = chart_rough(discs) if pre == "chart_" else brass_rough(discs)
        P = fit_projection(rings, rough, P0, discs)
        base = SkinBase(king, king_P, P)
        prior = render([base(r, is_west(r)) for r in rings], rough.shape)
        B = held(chart_rough(discs, prior=prior) if pre == "chart_" else brass_cut(discs, prior), prior)
        flows = fit_flows(rings, base, B, SKIN_FLOW)       # (only the broad lie of the land: their land is less sure)
    return SheetMap(base, flows), B, P


def main():
    rings, regions = load_geo()
    data = {"about": "written by tools/worldwar/fit_ww_paintings.py (docs/ww_fit.md): the World War's regions on each "
                     "painted world sheet, in the sheet's pixels"}
    maps = {}
    king, king_P = None, None
    for pre in SHEETS:
        print("sheet '%s'" % pre)
        cache = os.environ.get("FIT_CACHE", "")      # (a scratch folder: a rerun skips the slow fits)
        cf = "%s/fit_%s.npz" % (cache, pre or "king")
        if cache and os.path.exists(cf):
            z = np.load(cf)
            land, P = z["land"], z["P"].tolist()
            M = SheetMap(Proj(P) if pre == "" else SkinBase(king, king_P, P), list(z["flows"]))
        else:
            M, land, P = fit_sheet(pre, rings, king, king_P)
            if cache:
                np.savez(cf, P=np.array(P), flows=np.array(M.flows), land=land)
        if pre == "":
            king, king_P = M, P
        maps[pre] = M
        data[pre] = {"file": "res://campaign/warmap_art/painted_%sworld.jpg" % pre,
                     "regions": snap_regions(regions, M, land, pre == "", REACH if pre == "" else SKIN_REACH),
                     "fit": painted_fit(M, rings, regions)}
    json.dump(data, open(OUT, "w"), separators=(",", ":"))
    open(OUT, "a").write("\n")
    print("wrote", OUT, "%d KB" % (os.path.getsize(OUT) // 1024))
    if len(sys.argv) > 2 and sys.argv[1] == "--check":
        check(data, maps, rings, regions, sys.argv[2])
        before(regions, sys.argv[2])


def before(regions, outdir):
    """The regions as the game placed them before (the campaign war map's world fit, no snapping)."""
    sys.path.insert(0, ROOT + "/tools/campaign")
    from fit_warmap_paintings import apply
    pt = json.load(open(ROOT + "/campaign/warmap.json"))["paintings"]["world"]

    def px(lon, lat):
        return apply(pt["west"] if lon < pt["hemi"] else pt["east"], lon, lat)
    regs = {}
    for r in regions:
        regs[r["id"]] = {"at": list(px(*r["at"])),
                         "shape": [[v for i in range(0, len(f) - 1, 2) for v in px(f[i], f[i + 1])] for f in r["shape"]]}
    for pre in SHEETS:
        save_crops(draw_regions(cv2.imread(ART % pre), regs), outdir, "%s_before" % (pre.rstrip("_") or "king"))


# ------------------------------------------------------------------ contact sheets

CROPS = {"europe": (780, 230, 1190, 520), "americas_n": (200, 200, 620, 500), "americas_s": (430, 460, 740, 800),
         "africa": (790, 360, 1110, 720), "asia": (1060, 220, 1460, 620), "world": (0, 0, 1536, 1024)}
COL = [(60, 60, 220), (40, 160, 40), (200, 90, 30), (150, 40, 160), (30, 150, 190), (190, 150, 20)]


def check(data, maps, rings, regions, outdir, tag="after"):
    os.makedirs(outdir, exist_ok=True)
    for pre in maps:
        save_crops(draw_regions(cv2.imread(ART % pre), data[pre]["regions"]), outdir,
                   "%s_%s" % (pre.rstrip("_") or "king", tag))


def draw_regions(img, regs, scale=3):
    """The sheet at 3x with every region washed in a colour, its outline and its town with the region's id."""
    big = cv2.resize(img, None, fx=scale, fy=scale, interpolation=cv2.INTER_CUBIC)
    over = big.copy()
    items = sorted(regs.items())
    for n, (rid, rg) in enumerate(items):
        for flat in rg["shape"]:
            p = np.array(flat).reshape(-1, 2) * scale
            cv2.fillPoly(over, [np.round(p * 4).astype(np.int32)], COL[n % len(COL)], shift=2)
    cv2.addWeighted(over, 0.38, big, 0.62, 0, big)
    for n, (rid, rg) in enumerate(items):
        for flat in rg["shape"]:
            p = np.array(flat).reshape(-1, 2) * scale
            cv2.polylines(big, [np.round(p * 4).astype(np.int32)], True, (20, 20, 20), 2, cv2.LINE_AA, shift=2)
    for n, (rid, rg) in enumerate(items):
        x, y = (np.array(rg["at"]) * scale).astype(int)
        cv2.circle(big, (x, y), 6, (0, 0, 0), -1)
        cv2.circle(big, (x, y), 4, (255, 255, 255), -1)
        cv2.putText(big, rid, (x + 7, y - 7), cv2.FONT_HERSHEY_SIMPLEX, 0.6, (0, 0, 0), 4, cv2.LINE_AA)
        cv2.putText(big, rid, (x + 7, y - 7), cv2.FONT_HERSHEY_SIMPLEX, 0.6, (255, 255, 255), 1, cv2.LINE_AA)
    return big


def save_crops(big, outdir, name, scale=3):
    for cn, (x0, y0, x1, y1) in CROPS.items():
        c = big[y0 * scale:y1 * scale, x0 * scale:x1 * scale]
        if cn == "world":
            c = cv2.resize(c, (1536, 1024), interpolation=cv2.INTER_AREA)
        cv2.imwrite("%s/%s_%s.jpg" % (outdir, name, cn), c, [cv2.IMWRITE_JPEG_QUALITY, 85])


if __name__ == "__main__":
    main()
