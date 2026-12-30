import numpy as np


def value(h, w, cells_x, cells_y, seed):
    rng = np.random.default_rng(seed)
    cx, cy = max(1, int(round(cells_x))), max(1, int(round(cells_y)))
    grid = rng.random((cy, cx)).astype(np.float32)
    ys = np.linspace(0, cy, h, endpoint=False, dtype=np.float32)
    xs = np.linspace(0, cx, w, endpoint=False, dtype=np.float32)
    y0, x0 = ys.astype(int), xs.astype(int)
    fy, fx = ys - y0, xs - x0
    fy = fy * fy * (3 - 2 * fy)
    fx = fx * fx * (3 - 2 * fx)
    y1, x1 = (y0 + 1) % cy, (x0 + 1) % cx
    top = grid[y0][:, x0] * (1 - fx) + grid[y0][:, x1] * fx
    bottom = grid[y1][:, x0] * (1 - fx) + grid[y1][:, x1] * fx
    return top * (1 - fy[:, None]) + bottom * fy[:, None]


def fbm(h, w, cells_x, cells_y, seed, octaves=5, gain=0.5):
    total, amp, norm = np.zeros((h, w), np.float32), 1.0, 0.0
    for o in range(octaves):
        total += amp * value(h, w, cells_x * 2 ** o, cells_y * 2 ** o, seed + o * 101)
        norm += amp
        amp *= gain
    return total / norm


def worley(h, w, cells_x, cells_y, seed):
    rng = np.random.default_rng(seed)
    cx, cy = max(1, int(cells_x)), max(1, int(cells_y))
    points = rng.random((cy, cx, 2)).astype(np.float32)
    ids = rng.random((cy, cx)).astype(np.float32)
    ys = (np.arange(h, dtype=np.float32) + 0.5) / h * cy
    xs = (np.arange(w, dtype=np.float32) + 0.5) / w * cx
    gx, gy = np.meshgrid(xs, ys)
    ix, iy = gx.astype(int), gy.astype(int)
    first = np.full((h, w), 9.0, np.float32)
    second = first.copy()
    cell = np.zeros((h, w), np.float32)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            jx, jy = (ix + dx) % cx, (iy + dy) % cy
            px = ix + dx + points[jy, jx, 0]
            py = iy + dy + points[jy, jx, 1]
            d = np.hypot(gx - px, gy - py)
            closer = d < first
            second = np.where(closer, first, np.minimum(second, d))
            cell = np.where(closer, ids[jy, jx], cell)
            first = np.where(closer, d, first)
    return first, second, cell


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    a, b = np.asarray(a, np.float32), np.asarray(b, np.float32)
    return a + (b - a) * t[..., None]


def ramp(t, stops):
    positions = [s[0] for s in stops]
    colours = np.array([s[1] for s in stops], np.float32)
    return np.stack([np.interp(t, positions, colours[:, i]) for i in range(3)], axis=-1).astype(np.float32)
