#!/usr/bin/env python3
"""Bijective stylized cartographic warp (Europe expansion) for LIALO's 3D Globe.

Exact mathematical contract matching scripts/world/geographic_locator.gd bit-for-bit:
  1. Latitude warp w_lat(lat) on [-90, 90]:
     721-sample lookup table (0.25 deg steps) from strictly positive density
     rho_lat(y) = 1.0 + 0.95 * exp(-((y - 48.0) / 15.0)^2) - 0.44 * exp(-((y - 2.0) / 22.0)^2),
     trapezoidally integrated and normalized to [-90.0, +90.0].
  2. Longitude warp w_lon(lon, lat) centered on LON_C = 14.0:
     721-sample lookup table (0.5 deg steps, dx in [-180, 180]) from strictly positive density
     rho_lon(dx) = 1.0 + 0.88 * exp(-(dx / 26.0)^2) - 0.25 * exp(-((abs(dx) - 105.0) / 45.0)^2),
     trapezoidally integrated and normalized so f(-180)=-180, f(0)=0, f(+180)=+180.
     w_lon = wrap_180(14.0 + lerp(dlon, f(dlon), 0.18 + 0.82 * exp(-((lat - 48.0) / 30.0)^2))).
  3. Inverse unwarp_lon_lat(w_lon, w_lat):
     Exact piecewise-linear inverse on w_lat table + monotone bisection on dlon.
"""

from __future__ import annotations

import math
import numpy as np

LON_C: float = 14.0
LAT_TABLE_SIZE: int = 721
LAT_STEP: float = 0.25
LON_TABLE_SIZE: int = 721
LON_STEP: float = 0.5


def _build_tables() -> tuple[np.ndarray, np.ndarray, np.ndarray, np.ndarray]:
    lat_pts = np.array([-90.0 + i * LAT_STEP for i in range(LAT_TABLE_SIZE)], dtype=np.float64)
    rho_lat = np.array(
        [
            1.0
            + 0.95 * math.exp(-(((y - 48.0) / 15.0) ** 2))
            - 0.44 * math.exp(-(((y - 2.0) / 22.0) ** 2))
            for y in lat_pts
        ],
        dtype=np.float64,
    )
    cum_lat = np.zeros(LAT_TABLE_SIZE, dtype=np.float64)
    for i in range(1, LAT_TABLE_SIZE):
        cum_lat[i] = cum_lat[i - 1] + 0.5 * (rho_lat[i - 1] + rho_lat[i]) * LAT_STEP
    total_lat = cum_lat[-1]
    w_lat_table = np.array(
        [-90.0 + 180.0 * (c / total_lat) for c in cum_lat],
        dtype=np.float64,
    )
    w_lat_table[0] = -90.0
    w_lat_table[-1] = 90.0

    dx_pts = np.array([-180.0 + i * LON_STEP for i in range(LON_TABLE_SIZE)], dtype=np.float64)
    rho_lon = np.array(
        [
            1.0
            + 0.88 * math.exp(-((dx / 26.0) ** 2))
            - 0.25 * math.exp(-(((abs(dx) - 105.0) / 45.0) ** 2))
            for dx in dx_pts
        ],
        dtype=np.float64,
    )
    cum_lon = np.zeros(LON_TABLE_SIZE, dtype=np.float64)
    for i in range(1, LON_TABLE_SIZE):
        cum_lon[i] = cum_lon[i - 1] + 0.5 * (rho_lon[i - 1] + rho_lon[i]) * LON_STEP
    total_lon = cum_lon[-1]
    f_lon_table = np.array(
        [-180.0 + 360.0 * (c / total_lon) for c in cum_lon],
        dtype=np.float64,
    )
    f_lon_table[0] = -180.0
    f_lon_table[360] = 0.0
    f_lon_table[-1] = 180.0

    return lat_pts, w_lat_table, dx_pts, f_lon_table


_LAT_PTS, _W_LAT_TABLE, _DX_PTS, _F_LON_TABLE = _build_tables()
_W_LAT_LIST: list[float] = _W_LAT_TABLE.tolist()
_F_LON_LIST: list[float] = _F_LON_TABLE.tolist()


def wrap_180(deg: float) -> float:
    return ((deg + 180.0) % 360.0) - 180.0


def wrap_180_np(deg: np.ndarray) -> np.ndarray:
    return ((deg + 180.0) % 360.0) - 180.0


def warp_lat(lat: float) -> float:
    c_lat = -90.0 if lat < -90.0 else (90.0 if lat > 90.0 else float(lat))
    pos = (c_lat + 90.0) / LAT_STEP
    i0 = int(math.floor(pos))
    if i0 >= LAT_TABLE_SIZE - 1:
        i0 = LAT_TABLE_SIZE - 2
    elif i0 < 0:
        i0 = 0
    t = pos - i0
    v0 = _W_LAT_LIST[i0]
    return v0 + (_W_LAT_LIST[i0 + 1] - v0) * t


def unwarp_lat(w_lat: float) -> float:
    c_w = -90.0 if w_lat < -90.0 else (90.0 if w_lat > 90.0 else float(w_lat))
    lo = 0
    hi = LAT_TABLE_SIZE - 1
    while lo + 1 < hi:
        mid = (lo + hi) >> 1
        if _W_LAT_LIST[mid] <= c_w:
            lo = mid
        else:
            hi = mid
    v0 = _W_LAT_LIST[lo]
    denom = _W_LAT_LIST[lo + 1] - v0
    t = (c_w - v0) / denom if denom > 1e-12 else 0.0
    return -90.0 + (lo + t) * LAT_STEP


def _eval_f_lon(dlon: float) -> float:
    c_d = -180.0 if dlon < -180.0 else (180.0 if dlon > 180.0 else float(dlon))
    pos = (c_d + 180.0) / LON_STEP
    i0 = int(math.floor(pos))
    if i0 >= LON_TABLE_SIZE - 1:
        i0 = LON_TABLE_SIZE - 2
    elif i0 < 0:
        i0 = 0
    t = pos - i0
    v0 = _F_LON_LIST[i0]
    return v0 + (_F_LON_LIST[i0 + 1] - v0) * t


def _eval_f_lon_np(dlon: np.ndarray) -> np.ndarray:
    c_d = np.clip(dlon, -180.0, 180.0)
    pos = (c_d + 180.0) / LON_STEP
    i0 = np.clip(np.floor(pos).astype(np.int32), 0, LON_TABLE_SIZE - 2)
    t = pos - i0
    v0 = _F_LON_TABLE[i0]
    return v0 + (_F_LON_TABLE[i0 + 1] - v0) * t


def warp_lon_lat(lon: float, lat: float) -> tuple[float, float]:
    """Warp geographic (lon, lat) in degrees to stylized sphere-angle (w_lon, w_lat)."""
    c_lat = -90.0 if lat < -90.0 else (90.0 if lat > 90.0 else float(lat))
    w_lat = warp_lat(c_lat)
    dlon = wrap_180(float(lon) - LON_C)
    eu_w = math.exp(-(((c_lat - 48.0) / 30.0) ** 2))
    blend = 0.18 + 0.82 * eu_w
    w_dlon = dlon + (_eval_f_lon(dlon) - dlon) * blend
    w_lon = wrap_180(LON_C + w_dlon)
    return (w_lon, w_lat)


def unwarp_lon_lat(w_lon: float, w_lat: float) -> tuple[float, float]:
    """Invert stylized sphere-angle (w_lon, w_lat) back to geographic (lon, lat)."""
    lat = unwarp_lat(w_lat)
    eu_w = math.exp(-(((lat - 48.0) / 30.0) ** 2))
    blend = 0.18 + 0.82 * eu_w
    target = wrap_180(float(w_lon) - LON_C)
    lo = -180.0
    hi = 180.0
    for _ in range(22):
        mid = 0.5 * (lo + hi)
        val = mid + (_eval_f_lon(mid) - mid) * blend
        if val < target:
            lo = mid
        else:
            hi = mid
    dlon = 0.5 * (lo + hi)
    lon = wrap_180(LON_C + dlon)
    return (lon, lat)


def warp_lon_lat_np(lon: np.ndarray | float, lat: np.ndarray | float) -> tuple[np.ndarray, np.ndarray]:
    """Vectorized numpy version of warp_lon_lat."""
    lon_a, lat_a = np.broadcast_arrays(
        np.asarray(lon, dtype=np.float64),
        np.asarray(lat, dtype=np.float64),
    )
    c_lat = np.clip(lat_a, -90.0, 90.0)
    pos_lat = (c_lat + 90.0) / LAT_STEP
    i0_lat = np.clip(np.floor(pos_lat).astype(np.int32), 0, LAT_TABLE_SIZE - 2)
    t_lat = pos_lat - i0_lat
    w_lat = _W_LAT_TABLE[i0_lat] + (_W_LAT_TABLE[i0_lat + 1] - _W_LAT_TABLE[i0_lat]) * t_lat

    dlon = wrap_180_np(lon_a - LON_C)
    eu_w = np.exp(-(((c_lat - 48.0) / 30.0) ** 2))
    blend = 0.18 + 0.82 * eu_w
    w_dlon = dlon + (_eval_f_lon_np(dlon) - dlon) * blend
    w_lon = wrap_180_np(LON_C + w_dlon)
    return (w_lon, w_lat)


def unwarp_lon_lat_np(w_lon: np.ndarray | float, w_lat: np.ndarray | float) -> tuple[np.ndarray, np.ndarray]:
    """Vectorized numpy version of unwarp_lon_lat."""
    w_lon_a, w_lat_a = np.broadcast_arrays(
        np.asarray(w_lon, dtype=np.float64),
        np.asarray(w_lat, dtype=np.float64),
    )
    c_w_lat = np.clip(w_lat_a, -90.0, 90.0)
    lat = np.interp(c_w_lat, _W_LAT_TABLE, _LAT_PTS)

    eu_w = np.exp(-(((lat - 48.0) / 30.0) ** 2))
    blend = 0.18 + 0.82 * eu_w
    target = wrap_180_np(w_lon_a - LON_C)

    lo = np.full_like(target, -180.0, dtype=np.float64)
    hi = np.full_like(target, 180.0, dtype=np.float64)
    for _ in range(22):
        mid = 0.5 * (lo + hi)
        val = mid + (_eval_f_lon_np(mid) - mid) * blend
        go_right = val < target
        lo = np.where(go_right, mid, lo)
        hi = np.where(go_right, hi, mid)
    dlon = 0.5 * (lo + hi)
    lon = wrap_180_np(LON_C + dlon)
    return (lon, lat)


def _self_test() -> int:
    # 1. Verify strictly positive densities & endpoints
    assert _W_LAT_LIST[0] == -90.0 and _W_LAT_LIST[-1] == 90.0
    assert _F_LON_LIST[0] == -180.0 and _F_LON_LIST[360] == 0.0 and _F_LON_LIST[-1] == 180.0
    assert all(_W_LAT_LIST[i] < _W_LAT_LIST[i + 1] for i in range(LAT_TABLE_SIZE - 1))
    assert all(_F_LON_LIST[i] < _F_LON_LIST[i + 1] for i in range(LON_TABLE_SIZE - 1))

    # 2. Dense roundtrip accuracy + scalar vs numpy equivalence
    lons = np.linspace(-179.9, 179.9, 121)
    lats = np.linspace(-89.9, 89.9, 91)
    lon_g, lat_g = np.meshgrid(lons, lats)
    w_lon_g, w_lat_g = warp_lon_lat_np(lon_g, lat_g)
    rt_lon_g, rt_lat_g = unwarp_lon_lat_np(w_lon_g, w_lat_g)

    err_lon = np.abs(wrap_180_np(rt_lon_g - lon_g))
    err_lat = np.abs(rt_lat_g - lat_g)
    max_err_np = float(max(np.max(err_lon), np.max(err_lat)))

    sample_pts = [
        (-180.0, 0.0), (-166.0, 48.0), (-87.6, 41.9), (-72.3, 18.5),
        (-9.0, 36.0), (12.5, 41.9), (14.4, 50.1), (30.8, 26.8),
        (31.0, 60.0), (139.7, 35.7), (179.5, -17.5), (0.0, -90.0), (0.0, 90.0),
    ]
    max_err_scalar = 0.0
    max_scalar_np_diff = 0.0
    for slon, slat in sample_pts:
        wl, wt = warp_lon_lat(slon, slat)
        wl_n, wt_n = warp_lon_lat_np(slon, slat)
        max_scalar_np_diff = max(
            max_scalar_np_diff,
            abs(wrap_180(wl - float(wl_n))),
            abs(wt - float(wt_n)),
        )
        rl, rt = unwarp_lon_lat(wl, wt)
        rl_n, rt_n = unwarp_lon_lat_np(wl, wt)
        max_scalar_np_diff = max(
            max_scalar_np_diff,
            abs(wrap_180(rl - float(rl_n))),
            abs(rt - float(rt_n)),
        )
        max_err_scalar = max(
            max_err_scalar,
            abs(wrap_180(rl - slon)),
            abs(rt - slat),
        )

    max_roundtrip_err = max(max_err_np, max_err_scalar)
    assert max_scalar_np_diff < 1e-9, f"Scalar/numpy mismatch: {max_scalar_np_diff}"
    assert max_roundtrip_err < 0.005, f"Roundtrip error {max_roundtrip_err:.6f} >= 0.005"
    assert max_roundtrip_err < 0.001, f"Roundtrip error {max_roundtrip_err:.6f} >= 0.001"

    # 3. Europe (lat 36..60, lon -9..31) area expansion check
    eu_lons = np.linspace(-9.0, 31.0, 121)
    eu_lats = np.linspace(36.0, 60.0, 97)
    d_lon = eu_lons[1] - eu_lons[0]
    d_lat = eu_lats[1] - eu_lats[0]
    e_lon_g, e_lat_g = np.meshgrid(eu_lons, eu_lats)
    ew_lon_g, ew_lat_g = warp_lon_lat_np(e_lon_g, e_lat_g)
    dw_lat_dlat = np.gradient(ew_lat_g, d_lat, axis=0)
    dw_lon_dlon = np.gradient(ew_lon_g, d_lon, axis=1)

    raw_eq_area = (60.0 - 36.0) * (31.0 - (-9.0))
    warped_eq_area = float(np.sum(dw_lat_dlat * dw_lon_dlon) * d_lat * d_lon)
    eq_ratio = warped_eq_area / raw_eq_area

    raw_sph_area = float(np.sum(np.cos(np.radians(e_lat_g))) * d_lat * d_lon)
    warped_sph_area = float(np.sum(np.cos(np.radians(ew_lat_g)) * dw_lat_dlat * dw_lon_dlon) * d_lat * d_lon)
    sph_ratio = warped_sph_area / raw_sph_area

    assert eq_ratio >= 2.2, f"Europe equirectangular area expansion {eq_ratio:.3f}x < 2.2x"
    assert sph_ratio >= 2.2, f"Europe spherical area expansion {sph_ratio:.3f}x < 2.2x"

    print(
        f"PASS: geo_stylized_warp self-test | max_roundtrip_err={max_roundtrip_err:.6f} deg | "
        f"scalar_np_diff={max_scalar_np_diff:.2e} | Europe expansion: eq={eq_ratio:.3f}x, sph={sph_ratio:.3f}x"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(_self_test())
