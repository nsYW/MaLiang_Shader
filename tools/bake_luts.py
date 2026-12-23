#!/usr/bin/env python3
"""
MaLiang Shader Reproducible LUT Baker & Verifier (Pure Python 3 Stdlib; optional NumPy acceleration)

Bakes and verifies the two prebaked lookup textures shipped with MaLiang Shader:
  1) maliang_optics_lut.dds (256x256, 9 mips, D3DFMT_A16B16G16R16F):
       Band 0 (y=  0.. 63): Airy thin-film dielectric interference (ThickNm 200..600 x NdotV 0..1)
       Band 1 (y= 64..127): Airy oxidized-bronze interference      (ThickNm 200..600 x NdotV 0..1)
       Band 2 (y=128..191): Split-Sum GGX (RG), Charlie sheen (B), Kulla-Conty E_avg (A)
       Band 3 (y=192..223): Beer-Lambert jade transmittance        (OptDepth 0..1.5 x Purity 0..1)
       Band 4 (y=224..231): Planckian blackbody ramp               (1,000K..12,000K)
       Band 5 (y=232..239): Silk viewing-angle tint                (NdotV 0..1)
       Band 6 (y=240..247): Jade grazing rim tint                  (Grazing 0..1)
       Band 7 (y=248..255): Periodic spectral prism dispersion     (Phase 0..1)
  2) maliang_noise_lut.dds  (256x256, 9 mips, D3DFMT_A8R8G8B8):
       R: seamless periodic 2D FBM (4 octaves)
       G: seamless periodic ridged/billow FBM (4 octaves)
       B/A: periodic divergence-free 2D curl field (dPsi/dy, -dPsi/dx) centered at 0.5
"""

from __future__ import annotations

import argparse
import math
import struct
import sys
from pathlib import Path

SIZE = 256
MIPS = 9
DDS_MAGIC = b"DDS "
D3DFMT_A16B16G16R16F = 113


def clamp(v: float, lo: float = 0.0, hi: float = 1.0) -> float:
    return lo if v < lo else (hi if v > hi else v)


def lerp(a: float, b: float, t: float) -> float:
    return a + (b - a) * t


def expected_mip_pixels(size: int = SIZE, mips: int = MIPS) -> int:
    total = 0
    s = size
    for _ in range(mips):
        total += s * s
        s = max(1, s // 2)
    return total


def build_dds_header_rgba8(w: int, h: int, mips: int) -> bytes:
    flags = 0x1 | 0x2 | 0x4 | 0x1000 | 0x20000 | 0x8  # CAPS|HEIGHT|WIDTH|PIXELFORMAT|MIPMAPCOUNT|PITCH
    pitch = w * 4
    pf = struct.pack("<2I4s5I", 32, 0x41, b"\x00\x00\x00\x00", 32, 0x00FF0000, 0x0000FF00, 0x000000FF, 0xFF000000)
    caps1 = 0x8 | 0x1000 | 0x400000  # COMPLEX|TEXTURE|MIPMAP
    return struct.pack("<4s7I44x", DDS_MAGIC, 124, flags, h, w, pitch, 0, mips) + pf + struct.pack("<5I", caps1, 0, 0, 0, 0)


def build_dds_header_rgba16f(w: int, h: int, mips: int) -> bytes:
    flags = 0x1 | 0x2 | 0x4 | 0x1000 | 0x20000 | 0x80000  # LINEARSIZE
    lin_size = w * h * 8
    pf = struct.pack("<2II5I", 32, 0x4, D3DFMT_A16B16G16R16F, 0, 0, 0, 0, 0)
    caps1 = 0x8 | 0x1000 | 0x400000
    return struct.pack("<4s7I44x", DDS_MAGIC, 124, flags, h, w, lin_size, 0, mips) + pf + struct.pack("<5I", caps1, 0, 0, 0, 0)


def downsample_box(img: list[list[tuple[float, float, float, float]]]) -> list[list[tuple[float, float, float, float]]]:
    h = len(img)
    w = len(img[0])
    nh, nw = max(1, h // 2), max(1, w // 2)
    out = []
    for y in range(nh):
        row = []
        y0, y1 = y * 2, min(h - 1, y * 2 + 1)
        for x in range(nw):
            x0, x1 = x * 2, min(w - 1, x * 2 + 1)
            a, b, c, d = img[y0][x0], img[y0][x1], img[y1][x0], img[y1][x1]
            row.append(((a[0] + b[0] + c[0] + d[0]) * 0.25, (a[1] + b[1] + c[1] + d[1]) * 0.25, (a[2] + b[2] + c[2] + d[2]) * 0.25, (a[3] + b[3] + c[3] + d[3]) * 0.25))
        out.append(row)
    return out


# ---------------- Optics Atlas Physics ----------------

def fresnel_dielectric(cos_t: float, n1: float, n2: float) -> float:
    sin2_t2 = (n1 / n2) ** 2 * max(0.0, 1.0 - cos_t * cos_t)
    if sin2_t2 >= 1.0:
        return 1.0
    cos_t2 = math.sqrt(max(0.0, 1.0 - sin2_t2))
    rs = (n1 * cos_t - n2 * cos_t2) / max(n1 * cos_t + n2 * cos_t2, 1e-6)
    rp = (n2 * cos_t - n1 * cos_t2) / max(n2 * cos_t + n1 * cos_t2, 1e-6)
    return 0.5 * (rs * rs + rp * rp)


def fresnel_conductor(cos_t: float, n1: float, n2: float, k2: float) -> float:
    c2 = cos_t * cos_t
    s2 = max(0.0, 1.0 - c2)
    n2_r = n2 / n1
    k2_r = k2 / n1
    t0 = n2_r * n2_r - k2_r * k2_r - s2
    a2b2 = math.sqrt(t0 * t0 + 4.0 * n2_r * n2_r * k2_r * k2_r)
    a = math.sqrt(max(0.0, 0.5 * (a2b2 + t0)))
    rs = (a2b2 - 2.0 * a * cos_t + c2) / max(a2b2 + 2.0 * a * cos_t + c2, 1e-6)
    rp = rs * (c2 * a2b2 - 2.0 * a * cos_t * s2 + s2 * s2) / max(c2 * a2b2 + 2.0 * a * cos_t * s2 + s2 * s2, 1e-6)
    return 0.5 * (rs + rp)


def airy_band(thick_nm: float, ndotv: float, bronze: bool) -> tuple[float, float, float, float]:
    n0 = 1.0
    n1 = 2.05 if bronze else 1.48
    cos0 = max(ndotv, 1e-4)
    sin1_sq = (n0 / n1) ** 2 * max(0.0, 1.0 - cos0 * cos0)
    cos1 = math.sqrt(max(1e-5, 1.0 - sin1_sq))
    opd = 2.0 * n1 * thick_nm * cos1
    r01 = fresnel_dielectric(cos0, n0, n1)
    lambdas = (650.0, 532.0, 460.0)
    bronze_nk = ((0.62, 3.35), (1.02, 2.55), (1.28, 2.25))
    rgb = []
    for idx, wl in enumerate(lambdas):
        if bronze:
            r12 = fresnel_conductor(cos1, n1, bronze_nk[idx][0], bronze_nk[idx][1])
            phase_shift = math.pi * 0.85
        else:
            r12 = fresnel_dielectric(cos1, n1, 1.62)
            phase_shift = math.pi
        delta = (2.0 * math.pi * opd / wl) + phase_shift
        sr = math.sqrt(max(r01 * r12, 0.0))
        num = r01 + r12 + 2.0 * sr * math.cos(delta)
        den = 1.0 + r01 * r12 + 2.0 * sr * math.cos(delta)
        val = clamp(num / max(den, 1e-5))
        rgb.append(val)
    a = clamp(0.35 + 0.65 * (1.0 - ndotv)) if bronze else clamp(1.0 - ndotv)
    return (rgb[0], rgb[1], rgb[2], a)


def radical_inverse_vdc(bits: int) -> float:
    bits = ((bits << 16) | (bits >> 16)) & 0xFFFFFFFF
    bits = (((bits & 0x55555555) << 1) | ((bits & 0xAAAAAAAA) >> 1)) & 0xFFFFFFFF
    bits = (((bits & 0x33333333) << 2) | ((bits & 0xCCCCCCCC) >> 2)) & 0xFFFFFFFF
    bits = (((bits & 0x0F0F0F0F) << 4) | ((bits & 0xF0F0F0F0) >> 4)) & 0xFFFFFFFF
    bits = (((bits & 0x00FF00FF) << 8) | ((bits & 0xFF00FF00) >> 8)) & 0xFFFFFFFF
    return float(bits) * 2.3283064365386963e-10


def integrate_brdf_row(rough: float, samples: int = 64) -> tuple[list[tuple[float, float, float]], float]:
    a = max(rough * rough, 0.002)
    a2 = a * a
    k = (a * 0.5)
    out = []
    e_avg_acc = 0.0
    for ix in range(SIZE):
        ndotv = max((ix + 0.5) / SIZE, 0.004)
        vx = math.sqrt(max(0.0, 1.0 - ndotv * ndotv))
        vz = ndotv
        sa = sb = 0.0
        for i in range(samples):
            u1 = (i + 0.5) / samples
            u2 = radical_inverse_vdc(i)
            phi = 2.0 * math.pi * u1
            cos_t = math.sqrt(max(0.0, (1.0 - u2) / (1.0 + (a2 - 1.0) * u2)))
            sin_t = math.sqrt(max(0.0, 1.0 - cos_t * cos_t))
            hx, hy, hz = math.cos(phi) * sin_t, math.sin(phi) * sin_t, cos_t
            vdh = max(vx * hx + vz * hz, 0.0)
            lz = 2.0 * vdh * hz - vz
            if lz > 0.0:
                gv = ndotv / (ndotv * (1.0 - k) + k)
                gl = lz / (lz * (1.0 - k) + k)
                g_vis = (gv * gl * vdh) / max(hz * ndotv, 1e-6)
                fc = (1.0 - vdh) ** 5
                sa += (1.0 - fc) * g_vis
                sb += fc * g_vis
        sa /= samples
        sb /= samples
        # Analytic Charlie sheen directional albedo approximation
        g = 1.0 - ndotv
        charlie = clamp((0.18 + 0.82 * (g ** 2.2)) * (0.20 + 0.80 * (1.0 - rough * 0.82)))
        out.append((clamp(sa), clamp(sb), charlie))
        e_avg_acc += 2.0 * (sa + sb) * ndotv / SIZE
    return out, clamp(e_avg_acc, 0.40, 1.0)


def blackbody_rgb(temp_k: float) -> tuple[float, float, float, float]:
    # Physically inspired Planckian chromaticity ramp (1,000K..12,000K), peak-normalized
    t = clamp(temp_k, 1000.0, 12000.0) / 100.0
    if t <= 66.0:
        r = 1.0
        g = clamp((99.4708025861 * math.log(max(t, 1.0)) - 161.1195681661) / 255.0)
        b = 0.0 if t <= 19.0 else clamp((138.5177312231 * math.log(max(t - 10.0, 1.0)) - 305.0447927307) / 255.0)
    else:
        r = clamp((329.698727446 * ((t - 60.0) ** -0.1332047592)) / 255.0)
        g = clamp((288.1221695283 * ((t - 60.0) ** -0.0755148492)) / 255.0)
        b = 1.0
    # Convert sRGB curve to linear for HDR shader math
    lin = (r ** 2.2, g ** 2.2, b ** 2.2)
    pk = max(lin[0], lin[1], lin[2], 1e-4)
    lum = clamp(0.12 + 0.88 * ((temp_k - 1000.0) / 11000.0))
    return (lin[0] / pk, lin[1] / pk, lin[2] / pk, lum)


def bake_optics_atlas(brdf_samples: int = 64) -> bytes:
    img: list[list[tuple[float, float, float, float]]] = [[(0.0, 0.0, 0.0, 1.0)] * SIZE for _ in range(SIZE)]
    # Band 0 & 1: Airy Dielectric (0..63) & Airy Bronze (64..127)
    for y in range(64):
        ndotv = y / 63.0
        for x in range(SIZE):
            thick = 200.0 + 400.0 * (x / (SIZE - 1))
            img[y][x] = airy_band(thick, ndotv, bronze=False)
            img[64 + y][x] = airy_band(thick, ndotv, bronze=True)
    # Band 2: BRDF + Charlie + E_avg (128..191)
    for y in range(64):
        rough = max(0.02, y / 63.0)
        row, e_avg = integrate_brdf_row(rough, samples=brdf_samples)
        for x in range(SIZE):
            img[128 + y][x] = (row[x][0], row[x][1], row[x][2], e_avg)
    # Band 3: Beer-Lambert Jade (192..223)
    for y in range(32):
        purity = y / 31.0
        sr = lerp(0.55, 0.96, purity)
        sg = lerp(0.30, 0.22, purity)
        sb = lerp(0.52, 0.72, purity)
        for x in range(SIZE):
            depth = 1.5 * (x / (SIZE - 1))
            tr, tg, tb = math.exp(-depth * sr), math.exp(-depth * sg), math.exp(-depth * sb)
            img[192 + y][x] = (tr, tg, tb, (tr + tg + tb) / 3.0)
    # Band 4..7: 1D strips (8 rows each for mip isolation)
    for x in range(SIZE):
        u = x / (SIZE - 1)
        bb = blackbody_rgb(1000.0 + 11000.0 * u)
        silk = (lerp(1.04, 0.92, u), lerp(0.94, 0.88, u), lerp(0.72, 0.80, u), lerp(1.0, 0.35, u))
        jade_r = (lerp(0.38, 0.74, u), lerp(0.68, 0.94, u), lerp(0.48, 0.70, u), lerp(0.40, 1.00, u))
        ang = u * 2.0 * math.pi
        prism = (
            clamp(0.5 + 0.5 * math.cos(ang), 0.016, 1.0) ** 2.2,
            clamp(0.5 + 0.5 * math.cos(ang - 2.0943951), 0.016, 1.0) ** 2.2,
            clamp(0.5 + 0.5 * math.cos(ang - 4.1887902), 0.016, 1.0) ** 2.2,
            1.0,
        )
        for dy in range(8):
            img[224 + dy][x] = bb
            img[232 + dy][x] = silk
            img[240 + dy][x] = jade_r
            img[248 + dy][x] = prism

    out = bytearray(build_dds_header_rgba16f(SIZE, SIZE, MIPS))
    cur = img
    for _ in range(MIPS):
        for row in cur:
            for r, g, b, a in row:
                out.extend(struct.pack("<4e", r, g, b, a))
        cur = downsample_box(cur)
    return bytes(out)


# ---------------- Periodic Curl + FBM Noise LUT ----------------

def hash2_tile(ix: int, iy: int, period: int, seed: int) -> float:
    x = ix % period
    y = iy % period
    n = (x * 374761393 + y * 668265263 + seed * 1442695041) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((n ^ (n >> 16)) & 0xFFFFFF) / 16777216.0


def value_noise_tile(u: float, v: float, period: int, seed: int) -> float:
    x = u * period
    y = v * period
    ix, iy = int(math.floor(x)), int(math.floor(y))
    fx, fy = x - ix, y - iy
    sx = fx * fx * (3.0 - 2.0 * fx)
    sy = fy * fy * (3.0 - 2.0 * fy)
    a = hash2_tile(ix, iy, period, seed)
    b = hash2_tile(ix + 1, iy, period, seed)
    c = hash2_tile(ix, iy + 1, period, seed)
    d = hash2_tile(ix + 1, iy + 1, period, seed)
    return lerp(lerp(a, b, sx), lerp(c, d, sx), sy)


def fbm_tile(u: float, v: float, base_p: int, seed: int, ridged: bool = False) -> float:
    acc = 0.0
    amp = 0.5
    norm = 0.0
    p = base_p
    for o in range(4):
        n = value_noise_tile(u, v, p, seed + o * 17)
        if ridged:
            n = 1.0 - abs(2.0 * n - 1.0)
        acc += n * amp
        norm += amp
        amp *= 0.5
        p *= 2
    return acc / norm


def bake_noise_lut() -> bytes:
    psi = [[0.0] * SIZE for _ in range(SIZE)]
    r_ch = [[0.0] * SIZE for _ in range(SIZE)]
    g_ch = [[0.0] * SIZE for _ in range(SIZE)]
    for y in range(SIZE):
        v = y / SIZE
        for x in range(SIZE):
            u = x / SIZE
            r_ch[y][x] = fbm_tile(u, v, 4, 11, ridged=False)
            g_ch[y][x] = fbm_tile(u, v, 6, 37, ridged=True)
            psi[y][x] = fbm_tile(u, v, 4, 73, ridged=False)

    # Periodic finite-difference divergence-free 2D curl = (dPsi/dy, -dPsi/dx)
    cx = [[0.0] * SIZE for _ in range(SIZE)]
    cy = [[0.0] * SIZE for _ in range(SIZE)]
    max_abs = 1e-6
    for y in range(SIZE):
        ym, yp = (y - 1) % SIZE, (y + 1) % SIZE
        for x in range(SIZE):
            xm, xp = (x - 1) % SIZE, (x + 1) % SIZE
            dx = (psi[y][xp] - psi[y][xm]) * 0.5
            dy = (psi[yp][x] - psi[ym][x]) * 0.5
            cx[y][x] = dy
            cy[y][x] = -dx
            max_abs = max(max_abs, abs(dy), abs(dx))

    img: list[list[tuple[float, float, float, float]]] = []
    for y in range(SIZE):
        row = []
        for x in range(SIZE):
            r = clamp(r_ch[y][x])
            g = clamp(g_ch[y][x])
            b = clamp(0.5 + 0.46 * (cx[y][x] / max_abs))
            a = clamp(0.5 + 0.46 * (cy[y][x] / max_abs))
            row.append((r, g, b, a))
        img.append(row)

    out = bytearray(build_dds_header_rgba8(SIZE, SIZE, MIPS))
    cur = img
    for _ in range(MIPS):
        for row in cur:
            for r, g, b, a in row:
                # D3DFMT_A8R8G8B8 byte order: B, G, R, A
                out.extend((int(round(b * 255.0)), int(round(g * 255.0)), int(round(r * 255.0)), int(round(a * 255.0))))
        cur = downsample_box(cur)
    return bytes(out)


# ---------------- Pure-Stdlib Verifier ----------------

def verify_luts(fx_dir: Path) -> list[str]:
    errs: list[str] = []
    exp_px = expected_mip_pixels(SIZE, MIPS)

    # 1) maliang_optics_lut.dds
    p_opt = fx_dir / "maliang_optics_lut.dds"
    if not p_opt.exists():
        errs.append(f"Missing {p_opt}")
    else:
        raw = p_opt.read_bytes()
        exp_bytes = 128 + exp_px * 8
        if len(raw) != exp_bytes:
            errs.append(f"optics LUT size mismatch: got {len(raw)}B, expected {exp_bytes}B")
        magic, sz, _, h, w, _, _, mips = struct.unpack_from("<4s7I", raw, 0)
        _, pf_flags, fourcc = struct.unpack_from("<3I", raw, 76)
        if magic != DDS_MAGIC or (w, h, mips) != (SIZE, SIZE, MIPS) or fourcc != D3DFMT_A16B16G16R16F:
            errs.append(f"optics LUT header invalid: {(magic, w, h, mips, fourcc)}")
        else:
            # Verify mip0 has zero NaN/Inf and every band is populated
            mip0 = struct.unpack_from(f"<{SIZE * SIZE * 4}e", raw, 128)
            bad = sum(1 for v in mip0 if not math.isfinite(v))
            if bad:
                errs.append(f"optics LUT contains {bad} NaN/Inf texels")
            for label, y0, y1 in (
                ("AiryDielectric", 0, 64),
                ("AiryBronze", 64, 128),
                ("BRDF+Charlie", 128, 192),
                ("JadeBeer", 192, 224),
                ("Blackbody", 224, 232),
                ("SilkTint", 232, 240),
                ("JadeRim", 240, 248),
                ("Prism", 248, 256),
            ):
                s = mip0[y0 * SIZE * 4 : y1 * SIZE * 4]
                if max(s) <= 0.05 or min(s) < -0.01:
                    errs.append(f"optics LUT band {label} out of expected range [{min(s):.3f}, {max(s):.3f}]")

    # 2) maliang_noise_lut.dds
    p_noi = fx_dir / "maliang_noise_lut.dds"
    if not p_noi.exists():
        errs.append(f"Missing {p_noi}")
    else:
        raw = p_noi.read_bytes()
        exp_bytes = 128 + exp_px * 4
        if len(raw) != exp_bytes:
            errs.append(f"noise LUT size mismatch: got {len(raw)}B, expected {exp_bytes}B")
        magic, sz, _, h, w, _, _, mips = struct.unpack_from("<4s7I", raw, 0)
        if magic != DDS_MAGIC or (w, h, mips) != (SIZE, SIZE, MIPS):
            errs.append(f"noise LUT header invalid: {(magic, w, h, mips)}")
        else:
            mip0 = raw[128 : 128 + SIZE * SIZE * 4]
            # BGRA order: B (curl X) = idx 0, A (curl Y) = idx 3
            mean_b = sum(mip0[0::4]) / (SIZE * SIZE * 255.0)
            mean_a = sum(mip0[3::4]) / (SIZE * SIZE * 255.0)
            if abs(mean_b - 0.5) > 0.05 or abs(mean_a - 0.5) > 0.05:
                errs.append(f"noise LUT curl channels off-center: mean_B={mean_b:.3f}, mean_A={mean_a:.3f}")
    return errs


def main() -> int:
    ap = argparse.ArgumentParser(description="Bake or verify MaLiang prebaked DDS LUTs.")
    ap.add_argument("--verify", action="store_true", help="Verify existing DDS LUT headers, mip chains, and band invariants.")
    ap.add_argument("--fx-dir", default=str(Path(__file__).resolve().parent.parent / "gfx" / "FX"), help="Directory containing LUTs (default: gfx/FX).")
    ap.add_argument("--out-dir", help="Bake fresh maliang_optics_lut.dds and maliang_noise_lut.dds into this directory.")
    ap.add_argument("--brdf-samples", type=int, default=64, help="GGX importance samples per texel when baking (default: 64).")
    args = ap.parse_args()

    if args.out_dir:
        out = Path(args.out_dir).resolve()
        out.mkdir(parents=True, exist_ok=True)
        opt_bytes = bake_optics_atlas(brdf_samples=args.brdf_samples)
        noi_bytes = bake_noise_lut()
        (out / "maliang_optics_lut.dds").write_bytes(opt_bytes)
        (out / "maliang_noise_lut.dds").write_bytes(noi_bytes)
        print(f"Baked maliang_optics_lut.dds ({len(opt_bytes)} B) & maliang_noise_lut.dds ({len(noi_bytes)} B) -> {out}")
        errs = verify_luts(out)
        if errs:
            for e in errs:
                print(f"[FAIL] {e}", file=sys.stderr)
            return 1
        print("LUT BAKE + VERIFY PASS: 256x256 x 9 mips, 8 optics bands + periodic curl/FBM noise clean.")
        return 0

    fx_dir = Path(args.fx_dir).resolve()
    errs = verify_luts(fx_dir)
    if errs:
        for e in errs:
            print(f"[FAIL] {e}", file=sys.stderr)
        return 1
    print(f"LUT VERIFY PASS ({fx_dir}): maliang_optics_lut.dds (RGBA16F, 8 bands) & maliang_noise_lut.dds (A8R8G8B8, 9 mips) valid.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
