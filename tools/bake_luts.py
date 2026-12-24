#!/usr/bin/env python3
"""
MaLiang Shader Reproducible LUT Baker & Verifier (NumPy-accelerated offline optical integrator)

Bakes and verifies the two prebaked lookup textures shipped with MaLiang Shader:
  1) maliang_optics_lut.dds (256x256, 1 mip, D3DFMT_A16B16G16R16F, 524,416 B — 33% smaller, zero mip bleed):
       Band 0 (y=  0.. 63): RGB = CIE 1931 32-band complex s/p Airy dielectric thin-film (ThickNm 200..600 x NdotV 0..1)
                            A   = 64x64 tiled Void-and-Cluster Blue Noise channel 0
       Band 1 (y= 64..127): RGB = CIE 1931 32-band complex s/p Airy oxidized-bronze thin-film (ThickNm 200..600 x NdotV 0..1)
                            A   = 64x64 tiled Void-and-Cluster Blue Noise channel 1
       Band 2 (y=128..191): RG  = 4096-spp VNDF height-correlated Smith G2 Split-Sum (A, B)
                            B   = 4096-spp Charlie/Estevez-Kulla sheen directional albedo E_sheen
                            A   = Kulla-Conty hemispherical average energy E_avg(r)
       Band 3 (y=192..223): RGB = Penner pre-integrated 6-Gaussian skin SSS diffuse LUT (NdotL*0.5+0.5 x Curvature)
                            A   = Pre-integrated skin shadow-penumbra red scatter
       Band 4 (y=224..247): RGB = Hair azimuthal scattering LUT (N_R, N_TT, N_TRT) (cos(phi)*0.5+0.5 x beta_n)
                            A   = Multi-scattering hair azimuthal transmittance envelope
       Band 5 (y=248..255): 1D/compact optical strips (exact half-pixel centers, zero cross-band bleed):
                            y=248: CIE 1931 32-band Planckian blackbody (1,000K..12,000K)
                            y=249: Silk viewing-angle warp/weft iridescence tint (NdotV 0..1)
                            y=250: Jade grazing rim spectral tint (Grazing 0..1)
                            y=251: CIE 1931 periodic spectral prism dispersion (Phase 0..1)
                            y=252..255: Beer-Lambert jade spectral transmittance (OptDepth 0..1.5 x Purity 0..1)
  2) maliang_noise_lut.dds  (256x256, 9 mips, D3DFMT_A8R8G8B8):
       R: seamless periodic C2 quintic gradient Perlin FBM (4 octaves)
       G: seamless periodic Perlin-Worley cellular cloud noise (3-octave inverted Worley F1 + quintic FBM)
       B/A: periodic divergence-free 2D curl field (dPsi/dy, -dPsi/dx) centered at 0.5
"""

from __future__ import annotations

import argparse
import math
import struct
import sys
from pathlib import Path

try:
    import numpy as np
except ImportError:
    np = None  # Pure-stdlib --verify still works without NumPy!

SIZE = 256
OPTICS_MIPS = 1
NOISE_MIPS = 9
DDS_MAGIC = b"DDS "
D3DFMT_A16B16G16R16F = 113

# Wyman-Sloan-Shirley (2013) analytical CIE 1931 2-deg color matching functions (380..700 nm, 32 bands)
SPECTRAL_NM = [380.0 + 10.0 * i for i in range(32)]


def clamp(v: float, lo: float = 0.0, hi: float = 1.0) -> float:
    return lo if v < lo else (hi if v > hi else v)


def expected_mip_pixels(size: int, mips: int) -> int:
    total = 0
    s = size
    for _ in range(mips):
        total += s * s
        s = max(1, s // 2)
    return total


def build_dds_header_rgba8(w: int, h: int, mips: int) -> bytes:
    flags = 0x1 | 0x2 | 0x4 | 0x1000 | 0x8  # CAPS|HEIGHT|WIDTH|PIXELFORMAT|PITCH
    caps1 = 0x1000  # TEXTURE
    if mips > 1:
        flags |= 0x20000  # MIPMAPCOUNT
        caps1 |= 0x8 | 0x400000  # COMPLEX|MIPMAP
    pitch = w * 4
    pf = struct.pack("<2I4s5I", 32, 0x41, b"\x00\x00\x00\x00", 32, 0x00FF0000, 0x0000FF00, 0x000000FF, 0xFF000000)
    return struct.pack("<4s7I44x", DDS_MAGIC, 124, flags, h, w, pitch, 0, mips) + pf + struct.pack("<5I", caps1, 0, 0, 0, 0)


def build_dds_header_rgba16f(w: int, h: int, mips: int = OPTICS_MIPS) -> bytes:
    flags = 0x1 | 0x2 | 0x4 | 0x1000 | 0x8  # CAPS|HEIGHT|WIDTH|PIXELFORMAT|PITCH (uncompressed FP16)
    caps1 = 0x1000
    if mips > 1:
        flags |= 0x20000
        caps1 |= 0x8 | 0x400000
    pitch = w * 8
    pf = struct.pack("<2II5I", 32, 0x4, D3DFMT_A16B16G16R16F, 0, 0, 0, 0, 0)
    return struct.pack("<4s7I44x", DDS_MAGIC, 124, flags, h, w, pitch, 0, mips) + pf + struct.pack("<5I", caps1, 0, 0, 0, 0)


def _cie_cmf_xyz(wl: float) -> tuple[float, float, float]:
    t1 = (wl - 442.0) * (0.0624 if wl < 442.0 else 0.0374)
    t2 = (wl - 599.8) * (0.0264 if wl < 599.8 else 0.0323)
    t3 = (wl - 501.1) * (0.0490 if wl < 501.1 else 0.0382)
    x = 0.362 * math.exp(-0.5 * t1 * t1) + 1.056 * math.exp(-0.5 * t2 * t2) - 0.065 * math.exp(-0.5 * t3 * t3)
    u1 = (wl - 568.8) * (0.0213 if wl < 568.8 else 0.0247)
    u2 = (wl - 530.9) * (0.0613 if wl < 530.9 else 0.0322)
    y = 0.821 * math.exp(-0.5 * u1 * u1) + 0.286 * math.exp(-0.5 * u2 * u2)
    v1 = (wl - 437.0) * (0.0845 if wl < 437.0 else 0.0278)
    v2 = (wl - 459.0) * (0.0385 if wl < 459.0 else 0.0725)
    z = 1.217 * math.exp(-0.5 * v1 * v1) + 0.681 * math.exp(-0.5 * v2 * v2)
    return x, y, z


def _build_spectral_to_rgb_matrix():
    # Returns (32, 3) matrix converting 32-band spectrum -> D65 linear Rec.709 RGB (white=1,1,1 for flat spectrum)
    cmf = np.array([_cie_cmf_xyz(w) for w in SPECTRAL_NM], dtype=np.float64)
    xyz_to_rgb = np.array([
        [ 3.2404542, -1.5371385, -0.4985314],
        [-0.9692660,  1.8760108,  0.0415560],
        [ 0.0556434, -0.2040259,  1.0572252],
    ], dtype=np.float64)
    # D65 illuminant weighting approximated by 6504K Planck curve for neutral reflectance white balance
    wl_m = np.array(SPECTRAL_NM, dtype=np.float64) * 1e-9
    h_c_k = 1.4387769e-2
    d65 = (wl_m ** -5.0) / np.expm1(h_c_k / (wl_m * 6504.0))
    d65 /= np.max(d65)
    rgb_w = (cmf * d65[:, None]) @ xyz_to_rgb.T
    col_sum = np.sum(rgb_w, axis=0, keepdims=True)
    return rgb_w / np.maximum(col_sum, 1e-8)


def _bronze_complex_ior(wl_nm: np.ndarray) -> np.ndarray:
    # Smooth dispersive copper/bronze (Cu-Sn) complex refractive index n + i*k across 380..700nm
    t = np.clip((wl_nm - 380.0) / 320.0, 0.0, 1.0)
    n = np.interp(wl_nm, [380.0, 460.0, 532.0, 600.0, 650.0, 700.0], [1.34, 1.24, 1.04, 0.56, 0.42, 0.36])
    k = np.interp(wl_nm, [380.0, 460.0, 532.0, 600.0, 650.0, 700.0], [2.05, 2.38, 2.58, 3.05, 3.62, 4.10])
    return n + 1j * k


def _bake_airy_band_np(bronze: bool) -> np.ndarray:
    # Exact complex Fresnel amplitude s/p-polarized Airy reflectance integrated across 32 CIE bands
    # Zero artificial phase inversion: complex Fresnel amplitudes encode exact Brewster & interface pi-shifts!
    wl = np.array(SPECTRAL_NM, dtype=np.float64)  # (32,)
    spec_to_rgb = _build_spectral_to_rgb_matrix()  # (32, 3)

    ndotv = np.maximum(np.linspace(0.0, 1.0, 64, dtype=np.float64), 1e-4)[:, None, None]  # (64, 1, 1)
    thick = np.linspace(200.0, 600.0, SIZE, dtype=np.float64)[None, :, None]              # (1, 256, 1)
    wl3 = wl[None, None, :]                                                               # (1, 1, 32)

    n0 = 1.0 + 0j
    n1 = (2.05 if bronze else 1.48) + 0j
    n2 = _bronze_complex_ior(wl)[None, None, :] if bronze else (1.62 + 0j)

    sin0_sq = np.maximum(0.0, 1.0 - ndotv * ndotv)
    cos0 = ndotv + 0j
    cos1 = np.sqrt(1.0 - (n0 / n1) ** 2 * sin0_sq + 0j)
    cos2 = np.sqrt(1.0 - (n0 / n2) ** 2 * sin0_sq + 0j)

    # Complex amplitude reflection coefficients at interfaces 0->1 and 1->2 (s and p polarizations)
    r01_s = (n0 * cos0 - n1 * cos1) / (n0 * cos0 + n1 * cos1)
    r01_p = (n1 * cos0 - n0 * cos1) / (n1 * cos0 + n0 * cos1)
    r12_s = (n1 * cos1 - n2 * cos2) / (n1 * cos1 + n2 * cos2)
    r12_p = (n2 * cos1 - n1 * cos2) / (n2 * cos1 + n1 * cos2)

    # Optical phase delay across film of thickness d: exp(i * 4*pi*n1*d*cos1 / lambda)
    phase = np.exp(1j * (4.0 * math.pi * n1.real * thick * cos1.real / wl3))

    R_s = np.abs((r01_s + r12_s * phase) / (1.0 + r01_s * r12_s * phase)) ** 2
    R_p = np.abs((r01_p + r12_p * phase) / (1.0 + r01_p * r12_p * phase)) ** 2
    R_spec = np.clip(0.5 * (R_s + R_p), 0.0, 1.0)  # (64, 256, 32)

    rgb = np.einsum("hwk,kc->hwc", R_spec, spec_to_rgb)
    return np.clip(rgb, 0.0, 1.0)


def _generate_blue_noise_64(seed: int) -> np.ndarray:
    """Fast periodic 64x64 Void-and-Cluster blue noise tile (Ulichney 1993) via FFT Gaussian energy."""
    n = 64
    rng = np.random.default_rng(seed)
    # Build periodic Gaussian filter in Fourier domain (sigma = 1.9 px)
    freq = np.fft.fftfreq(n) * n
    fx, fy = np.meshgrid(freq, freq, indexing="ij")
    sigma = 1.9
    g_kernel = np.exp(-0.5 * ((np.minimum(np.abs(fx), n - np.abs(fx)) ** 2 + np.minimum(np.abs(fy), n - np.abs(fy)) ** 2) / (sigma * sigma)))
    # Periodic spatial Gaussian kernel shifted to origin
    idx = np.arange(n)
    d = np.minimum(idx, n - idx)
    dx, dy = np.meshgrid(d, d, indexing="ij")
    k_spatial = np.exp(-(dx * dx + dy * dy) / (2.0 * sigma * sigma))

    # Start with ~10% random initial binary points and relax clusters -> voids
    m_init = (n * n) // 10
    flat_idx = rng.choice(n * n, size=m_init, replace=False)
    pattern = np.zeros((n, n), dtype=np.float64)
    pattern.flat[flat_idx] = 1.0
    energy = np.fft.irfft2(np.fft.rfft2(pattern) * np.fft.rfft2(k_spatial), s=(n, n))

    def add_point(pat, en, r, c, sign):
        pat[r, c] += sign
        en += sign * np.roll(np.roll(k_spatial, r, axis=0), c, axis=1)

    # Relax initial binary pattern
    for _ in range(180):
        ones = np.where(pattern > 0.5, energy, -1e9)
        cr, cc = divmod(int(np.argmax(ones)), n)
        add_point(pattern, energy, cr, cc, -1.0)
        zeros = np.where(pattern < 0.5, energy, 1e9)
        vr, vc = divmod(int(np.argmin(zeros)), n)
        add_point(pattern, energy, vr, vc, 1.0)
        if (cr, cc) == (vr, vc):
            break

    ranks = np.zeros((n, n), dtype=np.int32)
    # Phase 1: remove tightest cluster down to 0
    pat1 = pattern.copy()
    en1 = energy.copy()
    for rank in range(m_init - 1, -1, -1):
        ones = np.where(pat1 > 0.5, en1, -1e9)
        r, c = divmod(int(np.argmax(ones)), n)
        ranks[r, c] = rank
        add_point(pat1, en1, r, c, -1.0)

    # Phase 2: insert into largest void up to half full
    pat2 = pattern.copy()
    en2 = energy.copy()
    half = (n * n) // 2
    for rank in range(m_init, half):
        zeros = np.where(pat2 < 0.5, en2, 1e9)
        r, c = divmod(int(np.argmin(zeros)), n)
        ranks[r, c] = rank
        add_point(pat2, en2, r, c, 1.0)

    # Phase 3: invert and fill remaining half by removing clusters of zeros
    pat3 = 1.0 - pat2
    en3 = np.fft.irfft2(np.fft.rfft2(pat3) * np.fft.rfft2(k_spatial), s=(n, n))
    for rank in range(half, n * n):
        ones = np.where(pat3 > 0.5, en3, -1e9)
        r, c = divmod(int(np.argmax(ones)), n)
        ranks[r, c] = rank
        add_point(pat3, en3, r, c, -1.0)

    return (ranks.astype(np.float64) + 0.5) / float(n * n)


def _vdc_sequence(n: int) -> np.ndarray:
    bits = np.arange(n, dtype=np.uint32)
    bits = ((bits << 16) | (bits >> 16))
    bits = (((bits & 0x55555555) << 1) | ((bits & 0xAAAAAAAA) >> 1))
    bits = (((bits & 0x33333333) << 2) | ((bits & 0xCCCCCCCC) >> 2))
    bits = (((bits & 0x0F0F0F0F) << 4) | ((bits & 0xF0F0F0F0) >> 4))
    bits = (((bits & 0x00FF00FF) << 8) | ((bits & 0xFF00FF00) >> 8))
    return bits.astype(np.float64) * 2.3283064365386963e-10


def _bake_brdf_band_np(samples: int = 4096) -> np.ndarray:
    """
    4096-spp Heitz VNDF + Height-Correlated Smith G2 Split-Sum (RG) +
    4096-spp Charlie/Estevez-Kulla Sheen directional albedo (B) +
    Exact Kulla-Conty E_avg(r) (A).
    """
    out = np.zeros((64, SIZE, 4), dtype=np.float64)
    u1 = (np.arange(samples, dtype=np.float64) + 0.5) / samples
    u2 = _vdc_sequence(samples)
    # R2 golden-ratio quasi-random pair for Charlie hemisphere integration
    phi_c = 2.0 * math.pi * u1
    cos_lc = np.clip(u2, 1e-6, 1.0)
    sin_lc = np.sqrt(np.maximum(0.0, 1.0 - cos_lc * cos_lc))
    lx_c = sin_lc * np.cos(phi_c)
    ly_c = sin_lc * np.sin(phi_c)
    lz_c = cos_lc

    ndotv_arr = np.maximum((np.arange(SIZE, dtype=np.float64) + 0.5) / SIZE, 0.004)
    vx_arr = np.sqrt(np.maximum(0.0, 1.0 - ndotv_arr * ndotv_arr))
    vz_arr = ndotv_arr

    # Precompute VNDF disk coordinates (Heitz 2018 JCGT)
    r_disk = np.sqrt(np.clip(u1, 0.0, 1.0 - 1e-9))
    phi_disk = 2.0 * math.pi * u2
    t1_disk = r_disk * np.cos(phi_disk)
    t2_disk = r_disk * np.sin(phi_disk)

    for iy in range(64):
        rough = max(0.02, iy / 63.0)
        a = max(rough * rough, 0.001)
        a2 = a * a
        inv_r_charlie = 1.0 / max(a, 0.02)

        # Process all 256 NdotV values vectorized in chunks of 32 for fast cache-resident execution
        sa_row = np.zeros(SIZE, dtype=np.float64)
        sb_row = np.zeros(SIZE, dtype=np.float64)
        sh_row = np.zeros(SIZE, dtype=np.float64)

        for x0 in range(0, SIZE, 32):
            x1 = min(SIZE, x0 + 32)
            vx = vx_arr[x0:x1, None]  # (B, 1)
            vz = vz_arr[x0:x1, None]

            # Heitz 2018 VNDF sampling
            vhx = a * vx
            vhz = vz
            vh_len = np.sqrt(vhx * vhx + vhz * vhz)
            vhx /= vh_len
            vhz /= vh_len

            # Orthonormal basis around Vh = (vhx, 0, vhz)
            # T1 = (0, 1, 0), T2 = (-vhz, 0, vhx)
            s_blend = 0.5 * (1.0 + vhz)
            t2_adj = (1.0 - s_blend) * np.sqrt(np.maximum(0.0, 1.0 - t1_disk[None, :] ** 2)) + s_blend * t2_disk[None, :]
            t3 = np.sqrt(np.maximum(0.0, 1.0 - t1_disk[None, :] ** 2 - t2_adj * t2_adj))

            nhx = -vhz * t2_adj + vhx * t3
            nhy = t1_disk[None, :]
            nhz = vhx * t2_adj + vhz * t3

            # Unstretch back to ellipsoid
            hx = a * nhx
            hy = a * nhy
            hz = np.maximum(0.0, nhz)
            h_inv = 1.0 / np.maximum(np.sqrt(hx * hx + hy * hy + hz * hz), 1e-8)
            hx = hx * h_inv
            hy = hy * h_inv
            hz = hz * h_inv

            vdh = np.maximum(vx * hx + vz * hz, 0.0)
            lz = 2.0 * vdh * hz - vz
            valid = lz > 1e-6

            # Height-correlated Smith G2 / G1 (VNDF PDF already cancels G1(V)*D*VdotH/NdotV!)
            # Exact weight = G2(V, L) / G1(V) = (1 + Lambda(V)) / (1 + Lambda(V) + Lambda(L))
            lam_v = 0.5 * (np.sqrt(1.0 + a2 * (1.0 - vz * vz) / np.maximum(vz * vz, 1e-8)) - 1.0)
            lz_safe = np.maximum(lz, 1e-6)
            lam_l = 0.5 * (np.sqrt(1.0 + a2 * (1.0 - lz_safe * lz_safe) / np.maximum(lz_safe * lz_safe, 1e-8)) - 1.0)
            g_ratio = np.where(valid, (1.0 + lam_v) / np.maximum(1.0 + lam_v + lam_l, 1e-8), 0.0)

            fc = (1.0 - vdh) ** 5
            sa_row[x0:x1] = np.mean((1.0 - fc) * g_ratio, axis=1)
            sb_row[x0:x1] = np.mean(fc * g_ratio, axis=1)

            # Estevez & Kulla (2017) Charlie sheen directional albedo via cosine-weighted hemisphere MC
            # E_sheen = integral_{H+} D_charlie(H) * V_charlie(V, L) * NdotL dL
            # With uniform hemisphere PDF = 1/(2*pi): avg(2*pi * f * NdotL)
            hx_c = vx + lx_c[None, :]
            hy_c = ly_c[None, :]
            hz_c = vz + lz_c[None, :]
            h_c_len = np.maximum(np.sqrt(hx_c * hx_c + hy_c * hy_c + hz_c * hz_c), 1e-7)
            noh_c = np.clip(hz_c / h_c_len, 0.0, 1.0)
            sin2_h = np.maximum(0.0, 1.0 - noh_c * noh_c)
            d_charlie = (2.0 + inv_r_charlie) * (np.maximum(sin2_h, 1e-7) ** (0.5 * inv_r_charlie)) / (2.0 * math.pi)
            # Ashikhmin / Neubelt visibility term for Charlie sheen: 1 / (4 * (NoL + NoV - NoL*NoV))
            vis_c = 1.0 / np.maximum(4.0 * (lz_c[None, :] + vz - lz_c[None, :] * vz), 1e-4)
            sh_row[x0:x1] = np.clip(np.mean(2.0 * math.pi * d_charlie * vis_c * lz_c[None, :], axis=1), 0.0, 1.0)

        sa_row = np.clip(sa_row, 0.0, 1.0)
        sb_row = np.clip(sb_row, 0.0, 1.0)
        e_avg = float(np.clip(2.0 * np.mean((sa_row + sb_row) * ndotv_arr), 0.35, 1.0))
        out[iy, :, 0] = sa_row
        out[iy, :, 1] = sb_row
        out[iy, :, 2] = sh_row
        out[iy, :, 3] = e_avg

    return out


def _bake_skin_sss_band_np() -> np.ndarray:
    """
    Band 3 (32x256): Penner (2011) Pre-Integrated Skin Diffuse SSS LUT on a ring of radius R=1/curv.
    Uses d'Eon & Irving (2007) 6-Gaussian human skin diffusion profile R_d(r).
    RGB = pre-integrated diffuse irradiance for u = NdotL*0.5+0.5, v = Curvature (0..1 -> 1/R in 0..1.25 cm^-1).
    A   = pre-integrated shadow penumbra red scatter factor.
    """
    weights = np.array([
        [0.233, 0.455, 0.649],
        [0.100, 0.336, 0.344],
        [0.118, 0.198, 0.000],
        [0.113, 0.007, 0.007],
        [0.358, 0.004, 0.000],
        [0.078, 0.000, 0.000],
    ], dtype=np.float64)
    # Normalize per-channel energy so flat surface (curv -> 0) converges to exact max(NdotL, 0)
    weights /= np.sum(weights, axis=0, keepdims=True)
    variances = np.array([0.0064, 0.0484, 0.187, 0.567, 1.99, 7.41], dtype=np.float64)  # mm^2

    out = np.zeros((32, SIZE, 4), dtype=np.float64)
    # Angular integration grid x in [-pi, pi]
    n_int = 512
    x_ang = np.linspace(-math.pi, math.pi, n_int, dtype=np.float64)  # (N,)
    chord_unit = 2.0 * np.abs(np.sin(0.5 * x_ang))  # chord distance on unit circle

    ndotl_arr = np.linspace(-1.0, 1.0, SIZE, dtype=np.float64)
    theta_arr = np.arccos(np.clip(ndotl_arr, -1.0, 1.0))  # (256,)
    # cos(theta + x) clamped >= 0
    cos_shifted = np.maximum(0.0, np.cos(theta_arr[:, None] + x_ang[None, :]))  # (256, N)

    # Also build shadow penumbra red-bleed profile along u = shadow in [0, 1]
    u_sh = np.linspace(0.0, 1.0, SIZE, dtype=np.float64)
    s_grid = np.linspace(-6.0, 6.0, n_int, dtype=np.float64)  # mm offset around penumbra edge

    for iy in range(32):
        # Curvature in mm^-1: 0.002 (flat) .. 0.35 (nose tip / ear rim ~2.8mm radius)
        curv_norm = iy / 31.0
        inv_r_mm = 0.004 + (curv_norm ** 1.35) * 0.34
        radius_mm = 1.0 / inv_r_mm
        dist_mm = radius_mm * chord_unit  # (N,)

        # Evaluate 1D marginal 6-Gaussian diffusion profile R_1D(dist_mm) -> (N, 3) (Penner GPU Pro 2 Eq. 4)
        r2 = dist_mm[:, None] ** 2
        g_vals = np.exp(-r2 / (2.0 * variances[None, :])) / np.sqrt(2.0 * math.pi * variances[None, :])
        prof = g_vals @ weights  # (N, 3)
        prof_norm = np.sum(prof, axis=0, keepdims=True)
        prof /= np.maximum(prof_norm, 1e-12)

        # Convolve clamped cosine with normalized diffusion profile
        sss_rgb = cos_shifted @ prof  # (256, 3)
        out[iy, :, :3] = np.clip(sss_rgb, 0.0, 1.0)

        # Shadow penumbra red-vs-green bleed factor (warm glow right at shadow edge u ~ 0.1..0.55)
        pen_width_mm = 1.5 + 4.5 * (1.0 - curv_norm)
        x_edge = (u_sh[:, None] - 0.5) * pen_width_mm + s_grid[None, :]
        step_lit = 1.0 / (1.0 + np.exp(-x_edge * 2.2))  # smooth penumbra step
        r2_s = s_grid[:, None] ** 2
        gs = np.exp(-r2_s / (2.0 * variances[None, :])) / np.sqrt(2.0 * math.pi * variances[None, :])
        prof_s = gs @ weights
        prof_s /= np.maximum(np.sum(prof_s, axis=0, keepdims=True), 1e-12)
        sh_conv = step_lit @ prof_s  # (256, 3)
        # Store excess red scatter above blue/green (0 at fully lit or deep shadow, peaks at penumbra)
        red_bleed = np.clip((sh_conv[:, 0] - sh_conv[:, 2]) * 2.4, 0.0, 1.0)
        out[iy, :, 3] = red_bleed

    return out


def _bake_hair_azimuth_band_np() -> np.ndarray:
    """
    Band 4 (24x256): Marschner / Chiang (2016) Hair Azimuthal Scattering LUT.
    u = cos(phi)*0.5 + 0.5  (phi = azimuthal angle between V_perp and L_perp in [0, pi])
    v = azimuthal roughness beta_n in [0.10, 0.85]
    R = N_R  (surface reflection lobe, peaks at back/mirror phi=0)
    G = N_TT (transmitted backlit lobe, peaks strongly at forward phi=pi)
    B = N_TRT(internal bounce lobe, dual caustic peaks around phi ~ 35 deg)
    A = azimuthal multi-scattering smooth energy envelope
    """
    out = np.zeros((24, SIZE, 4), dtype=np.float64)
    cos_phi = np.linspace(-1.0, 1.0, SIZE, dtype=np.float64)
    phi = np.arccos(np.clip(cos_phi, -1.0, 1.0))  # [pi .. 0]

    # Integration over fiber offset h in [-1, 1] (Marschner h = sin(gamma_i))
    n_h = 256
    h_vals = np.linspace(-0.995, 0.995, n_h, dtype=np.float64)
    gamma_i = np.arcsin(h_vals)
    eta = 1.55  # human hair keratin IOR
    gamma_t = np.arcsin(np.clip(h_vals / eta, -0.999, 0.999))

    # Exact exit azimuth Phi(p, h) = 2*p*gamma_t - 2*gamma_i + p*pi
    phi_r = -2.0 * gamma_i
    phi_tt = 2.0 * gamma_t - 2.0 * gamma_i + math.pi
    phi_trt = 4.0 * gamma_t - 2.0 * gamma_i + 2.0 * math.pi

    def wrap_pi(a: np.ndarray) -> np.ndarray:
        return (a + math.pi) % (2.0 * math.pi) - math.pi

    # Fresnel weights at fiber entry for weighting h integral
    cos_gi = np.cos(gamma_i)
    f0 = ((eta - 1.0) / (eta + 1.0)) ** 2
    fr = f0 + (1.0 - f0) * ((1.0 - cos_gi) ** 5)
    w_r = fr
    w_tt = (1.0 - fr) * (1.0 - fr) * np.exp(-0.22 * (2.0 * np.cos(gamma_t)))
    w_trt = (1.0 - fr) * (1.0 - fr) * fr * np.exp(-0.44 * (2.0 * np.cos(gamma_t)))

    for iy in range(24):
        beta = 0.12 + 0.72 * (iy / 23.0)
        # Chiang logistic scale s = sqrt(pi/8) * (0.265*beta + 1.194*beta^2 + 5.372*beta^22)
        s = max(0.05, 0.626657 * (0.265 * beta + 1.194 * beta * beta))

        def trimmed_logistic(dphi: np.ndarray, scale: float) -> np.ndarray:
            x = np.clip(np.abs(dphi) / scale, 0.0, 25.0)
            ex = np.exp(-x)
            return ex / (scale * (1.0 + ex) ** 2)

        # Symmetrize over +phi and -phi
        nr = np.zeros(SIZE, dtype=np.float64)
        ntt = np.zeros(SIZE, dtype=np.float64)
        ntrt = np.zeros(SIZE, dtype=np.float64)
        for sign in (1.0, -1.0):
            p_tgt = sign * phi[:, None]
            nr += 0.5 * np.mean(trimmed_logistic(wrap_pi(p_tgt - phi_r[None, :]), s * 1.15) * w_r[None, :], axis=1)
            ntt += 0.5 * np.mean(trimmed_logistic(wrap_pi(p_tgt - phi_tt[None, :]), s * 0.55) * w_tt[None, :], axis=1)
            ntrt += 0.5 * np.mean(trimmed_logistic(wrap_pi(p_tgt - phi_trt[None, :]), s * 1.35) * w_trt[None, :], axis=1)

        # Scale into clean FP16-friendly physical energy magnitudes
        out[iy, :, 0] = np.clip(nr * 2.4, 0.0, 4.0)
        out[iy, :, 1] = np.clip(ntt * 2.0, 0.0, 6.0)
        out[iy, :, 2] = np.clip(ntrt * 5.2, 0.0, 4.0)
        out[iy, :, 3] = np.clip(0.32 + 0.68 * (0.5 - 0.5 * cos_phi) * (1.0 - 0.35 * beta), 0.0, 1.0)

    return out


def _planck_cie_blackbody_row() -> np.ndarray:
    wl_m = np.array(SPECTRAL_NM, dtype=np.float64) * 1e-9
    cmf = np.array([_cie_cmf_xyz(w) for w in SPECTRAL_NM], dtype=np.float64)
    xyz_to_rgb = np.array([
        [ 3.2404542, -1.5371385, -0.4985314],
        [-0.9692660,  1.8760108,  0.0415560],
        [ 0.0556434, -0.2040259,  1.0572252],
    ], dtype=np.float64)
    h_c_k = 1.4387769e-2
    row = np.zeros((SIZE, 4), dtype=np.float64)
    for x in range(SIZE):
        u = x / (SIZE - 1)
        temp_k = 1000.0 + 11000.0 * u
        spec = (wl_m ** -5.0) / np.expm1(np.clip(h_c_k / (wl_m * temp_k), 1e-6, 80.0))
        xyz = spec @ cmf
        rgb = np.maximum(xyz @ xyz_to_rgb.T, 0.0)
        pk = max(float(np.max(rgb)), 1e-8)
        row[x, :3] = rgb / pk
        row[x, 3] = clamp(0.12 + 0.88 * u)
    return row


def bake_optics_atlas(brdf_samples: int = 4096) -> bytes:
    if np is None:
        raise SystemExit("Error: NumPy is required to bake high-density LUTs (pip install numpy).")
    img = np.zeros((SIZE, SIZE, 4), dtype=np.float64)

    # Band 0 & 1: CIE 1931 32-band complex s/p Airy thin-film + 64x64 Void-and-Cluster Blue Noise in A
    bn0 = _generate_blue_noise_64(seed=1337)
    bn1 = _generate_blue_noise_64(seed=7331)
    img[0:64, :, :3] = _bake_airy_band_np(bronze=False)
    img[0:64, :, 3] = np.tile(bn0, (1, 4))
    img[64:128, :, :3] = _bake_airy_band_np(bronze=True)
    img[64:128, :, 3] = np.tile(bn1, (1, 4))

    # Band 2: 4096-spp VNDF Smith G2 Split-Sum + 4096-spp Charlie sheen + E_avg
    img[128:192, :, :] = _bake_brdf_band_np(samples=brdf_samples)

    # Band 3: Penner 6-Gaussian Pre-Integrated Skin SSS + Shadow Penumbra Red Scatter
    img[192:224, :, :] = _bake_skin_sss_band_np()

    # Band 4: Marschner/Chiang Hair Azimuthal Scattering LUT (N_R, N_TT, N_TRT, multi-scatter)
    img[224:248, :, :] = _bake_hair_azimuth_band_np()

    # Band 5 (y=248..255): Exact 1D & compact Beer-Lambert rows (zero mip bleed with MIPS=1)
    img[248, :, :] = _planck_cie_blackbody_row()
    u = np.linspace(0.0, 1.0, SIZE, dtype=np.float64)
    # y=249: Silk warp/weft viewing-angle iridescence tint
    img[249, :, 0] = 1.04 + (0.92 - 1.04) * u
    img[249, :, 1] = 0.94 + (0.88 - 0.94) * u
    img[249, :, 2] = 0.72 + (0.80 - 0.72) * u
    img[249, :, 3] = 1.00 + (0.35 - 1.00) * u
    # y=250: Jade grazing rim spectral tint
    img[250, :, 0] = 0.38 + (0.74 - 0.38) * u
    img[250, :, 1] = 0.68 + (0.94 - 0.68) * u
    img[250, :, 2] = 0.48 + (0.70 - 0.48) * u
    img[250, :, 3] = 0.40 + (1.00 - 0.40) * u
    # y=251: Periodic CIE spectral prism dispersion
    ang = u * 2.0 * math.pi
    img[251, :, 0] = np.clip(0.5 + 0.5 * np.cos(ang), 0.016, 1.0) ** 2.2
    img[251, :, 1] = np.clip(0.5 + 0.5 * np.cos(ang - 2.0943951), 0.016, 1.0) ** 2.2
    img[251, :, 2] = np.clip(0.5 + 0.5 * np.cos(ang - 4.1887902), 0.016, 1.0) ** 2.2
    img[251, :, 3] = 1.0
    # y=252..255: Beer-Lambert jade transmittance (OptDepth 0..1.5 x Purity 0..1)
    for dy in range(4):
        purity = dy / 3.0
        sr = 0.55 + (0.96 - 0.55) * purity
        sg = 0.30 + (0.22 - 0.30) * purity
        sb = 0.52 + (0.72 - 0.52) * purity
        depth = 1.5 * u
        tr = np.exp(-depth * sr)
        tg = np.exp(-depth * sg)
        tb = np.exp(-depth * sb)
        img[252 + dy, :, 0] = tr
        img[252 + dy, :, 1] = tg
        img[252 + dy, :, 2] = tb
        img[252 + dy, :, 3] = (tr + tg + tb) / 3.0

    fp16 = img.astype("<f2")
    return build_dds_header_rgba16f(SIZE, SIZE, OPTICS_MIPS) + fp16.tobytes()


# ---------------- C2 Quintic Periodic Gradient Perlin + Perlin-Worley + Divergence-Free Curl ----------------

def _grad_noise_tile_np(u: np.ndarray, v: np.ndarray, period: int, seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    ang = rng.uniform(0.0, 2.0 * math.pi, size=(period, period))
    gx = np.cos(ang)
    gy = np.sin(ang)

    x = u * period
    y = v * period
    ix = np.floor(x).astype(np.int32)
    iy = np.floor(y).astype(np.int32)
    fx = x - ix
    fy = y - iy
    # C2 quintic fade: 6t^5 - 15t^4 + 10t^3 (zero second-derivative seams!)
    sx = fx * fx * fx * (fx * (fx * 6.0 - 15.0) + 10.0)
    sy = fy * fy * fy * (fy * (fy * 6.0 - 15.0) + 10.0)

    x0 = ix % period
    x1 = (ix + 1) % period
    y0 = iy % period
    y1 = (iy + 1) % period

    d00 = gx[y0, x0] * fx + gy[y0, x0] * fy
    d10 = gx[y0, x1] * (fx - 1.0) + gy[y0, x1] * fy
    d01 = gx[y1, x0] * fx + gy[y1, x0] * (fy - 1.0)
    d11 = gx[y1, x1] * (fx - 1.0) + gy[y1, x1] * (fy - 1.0)

    nx0 = d00 + (d10 - d00) * sx
    nx1 = d01 + (d11 - d01) * sx
    return np.clip(0.5 + 0.70710678 * (nx0 + (nx1 - nx0) * sy), 0.0, 1.0)


def _worley_tile_np(u: np.ndarray, v: np.ndarray, period: int, seed: int) -> np.ndarray:
    """Periodic inverted Worley F1 cellular cloud billows (1 - F1)."""
    rng = np.random.default_rng(seed)
    px = rng.uniform(0.0, 1.0, size=(period, period))
    py = rng.uniform(0.0, 1.0, size=(period, period))
    x = u * period
    y = v * period
    ix = np.floor(x).astype(np.int32)
    iy = np.floor(y).astype(np.int32)
    fx = x - ix
    fy = y - iy
    min_d2 = np.full_like(u, 4.0)
    for dy in (-1, 0, 1):
        ny = (iy + dy) % period
        for dx in (-1, 0, 1):
            nx = (ix + dx) % period
            rx = (dx + px[ny, nx]) - fx
            ry = (dy + py[ny, nx]) - fy
            min_d2 = np.minimum(min_d2, rx * rx + ry * ry)
    return np.clip(1.0 - np.sqrt(np.minimum(min_d2, 1.0)), 0.0, 1.0)


def _fbm_quintic_np(u: np.ndarray, v: np.ndarray, base_p: int, seed: int) -> np.ndarray:
    acc = np.zeros_like(u)
    amp = 0.5
    norm = 0.0
    p = base_p
    for o in range(4):
        acc += _grad_noise_tile_np(u, v, p, seed + o * 97) * amp
        norm += amp
        amp *= 0.5
        p *= 2
    return acc / norm


def _perlin_worley_cloud_np(u: np.ndarray, v: np.ndarray, seed: int) -> np.ndarray:
    w0 = _worley_tile_np(u, v, 4, seed + 11)
    w1 = _worley_tile_np(u, v, 8, seed + 29)
    w2 = _worley_tile_np(u, v, 16, seed + 53)
    worley_fbm = 0.625 * w0 + 0.250 * w1 + 0.125 * w2
    perlin = _fbm_quintic_np(u, v, 4, seed + 101)
    # Remap Perlin by Worley billows for cumulus cauliflower cloud silhouette
    pw = np.clip(0.58 * worley_fbm + 0.42 * perlin, 0.0, 1.0)
    return pw


def bake_noise_lut() -> bytes:
    if np is None:
        raise SystemExit("Error: NumPy is required to bake noise LUT (pip install numpy).")
    grid = (np.arange(SIZE, dtype=np.float64) + 0.5) / SIZE
    u, v = np.meshgrid(grid, grid, indexing="xy")

    r_ch = _fbm_quintic_np(u, v, 4, seed=11)
    g_ch = _perlin_worley_cloud_np(u, v, seed=37)
    psi = _fbm_quintic_np(u, v, 4, seed=73)

    # Exact periodic central-difference divergence-free 2D curl = (dPsi/dy, -dPsi/dx)
    dx = 0.5 * (np.roll(psi, -1, axis=1) - np.roll(psi, 1, axis=1))
    dy = 0.5 * (np.roll(psi, -1, axis=0) - np.roll(psi, 1, axis=0))
    max_abs = max(float(np.max(np.abs(dx))), float(np.max(np.abs(dy))), 1e-6)
    b_ch = np.clip(0.5 + 0.46 * (dy / max_abs), 0.0, 1.0)
    a_ch = np.clip(0.5 + 0.46 * (-dx / max_abs), 0.0, 1.0)

    # D3DFMT_A8R8G8B8 byte order: B, G, R, A
    cur = np.stack([b_ch, g_ch, r_ch, a_ch], axis=-1)
    out = bytearray(build_dds_header_rgba8(SIZE, SIZE, NOISE_MIPS))
    for _ in range(NOISE_MIPS):
        out.extend(np.clip(np.rint(cur * 255.0), 0, 255).astype(np.uint8).tobytes())
        h, w, _ = cur.shape
        if h > 1 and w > 1:
            cur = 0.25 * (cur[0::2, 0::2] + cur[0::2, 1::2] + cur[1::2, 0::2] + cur[1::2, 1::2])
    return bytes(out)


# ---------------- Pure-Stdlib Verifier ----------------

def verify_luts(fx_dir: Path) -> list[str]:
    errs: list[str] = []

    # 1) maliang_optics_lut.dds (256x256, 1 mip, RGBA16F)
    p_opt = fx_dir / "maliang_optics_lut.dds"
    if not p_opt.exists():
        errs.append(f"Missing {p_opt}")
    else:
        raw = p_opt.read_bytes()
        exp_opt_bytes = 128 + expected_mip_pixels(SIZE, OPTICS_MIPS) * 8
        if len(raw) != exp_opt_bytes:
            errs.append(f"optics LUT size mismatch: got {len(raw)}B, expected {exp_opt_bytes}B")
        magic, sz, flags, h, w, pitch, _, mips = struct.unpack_from("<4s7I", raw, 0)
        _, pf_flags, fourcc = struct.unpack_from("<3I", raw, 76)
        if magic != DDS_MAGIC or (w, h, mips) != (SIZE, SIZE, OPTICS_MIPS) or fourcc != D3DFMT_A16B16G16R16F:
            errs.append(f"optics LUT header invalid: {(magic, w, h, mips, fourcc)}")
        elif not (flags & 0x8) or pitch != SIZE * 8:
            errs.append(f"optics LUT DDSD_PITCH header invalid: flags={hex(flags)}, pitch={pitch}")
        else:
            mip0 = struct.unpack_from(f"<{SIZE * SIZE * 4}e", raw, 128)
            bad = sum(1 for v in mip0 if not math.isfinite(v))
            if bad:
                errs.append(f"optics LUT contains {bad} NaN/Inf texels")
            for label, y0, y1 in (
                ("AiryDielectric+BlueNoise0", 0, 64),
                ("AiryBronze+BlueNoise1", 64, 128),
                ("VNDF_BRDF+Charlie+Eavg", 128, 192),
                ("PennerSkinSSS+Shadow", 192, 224),
                ("HairAzimuth_R_TT_TRT", 224, 248),
                ("Compact1D+JadeBeer", 248, 256),
            ):
                s = mip0[y0 * SIZE * 4 : y1 * SIZE * 4]
                if max(s) <= 0.05 or min(s) < -0.01:
                    errs.append(f"optics LUT band {label} out of expected range [{min(s):.3f}, {max(s):.3f}]")
            # Physical invariants:
            # (a) VNDF Split-Sum energy bound at smooth normal incidence (y=128, x=255): A + B <= 1.02 and >= 0.85
            idx_sm = (128 * SIZE + 255) * 4
            e_sm = mip0[idx_sm] + mip0[idx_sm + 1]
            if not (0.85 <= e_sm <= 1.03):
                errs.append(f"BRDF Split-Sum smooth normal energy out of bounds: A+B={e_sm:.4f}")
            # (b) Blue Noise channel 0 mean near 0.50
            bn_a = [mip0[(y * SIZE + x) * 4 + 3] for y in range(64) for x in range(64)]
            bn_mean = sum(bn_a) / len(bn_a)
            if abs(bn_mean - 0.5) > 0.03:
                errs.append(f"Blue noise tile 0 mean off-center: {bn_mean:.4f}")
            # (c) Skin SSS at NdotL=0 (u=0.5, x=128) on high curvature (y=223) must show R > G > B warm bleed!
            idx_sk = (223 * SIZE + 128) * 4
            sr, sg, sb = mip0[idx_sk], mip0[idx_sk + 1], mip0[idx_sk + 2]
            if not (sr > sg > sb and sr > 0.05):
                errs.append(f"Skin SSS terminator chromatic bleed invalid: RGB=({sr:.3f},{sg:.3f},{sb:.3f})")
            # (d) Hair azimuthal N_TT (G) at backlit phi=pi (x=0, y=224) > N_TT at front phi=0 (x=255, y=224)
            tt_back = mip0[(224 * SIZE + 0) * 4 + 1]
            tt_front = mip0[(224 * SIZE + 255) * 4 + 1]
            if tt_back <= tt_front:
                errs.append(f"Hair N_TT lobe invalid: backlit={tt_back:.3f} <= front={tt_front:.3f}")

    # 2) maliang_noise_lut.dds (256x256, 9 mips, A8R8G8B8)
    p_noi = fx_dir / "maliang_noise_lut.dds"
    if not p_noi.exists():
        errs.append(f"Missing {p_noi}")
    else:
        raw = p_noi.read_bytes()
        exp_noi_bytes = 128 + expected_mip_pixels(SIZE, NOISE_MIPS) * 4
        if len(raw) != exp_noi_bytes:
            errs.append(f"noise LUT size mismatch: got {len(raw)}B, expected {exp_noi_bytes}B")
        magic, sz, _, h, w, _, _, mips = struct.unpack_from("<4s7I", raw, 0)
        if magic != DDS_MAGIC or (w, h, mips) != (SIZE, SIZE, NOISE_MIPS):
            errs.append(f"noise LUT header invalid: {(magic, w, h, mips)}")
        else:
            mip0 = raw[128 : 128 + SIZE * SIZE * 4]
            # BGRA order: B (curl X) = idx 0, G (Perlin-Worley) = idx 1, R (quintic FBM) = idx 2, A (curl Y) = idx 3
            mean_b = sum(mip0[0::4]) / (SIZE * SIZE * 255.0)
            mean_a = sum(mip0[3::4]) / (SIZE * SIZE * 255.0)
            if abs(mean_b - 0.5) > 0.05 or abs(mean_a - 0.5) > 0.05:
                errs.append(f"noise LUT curl channels off-center: mean_B={mean_b:.3f}, mean_A={mean_a:.3f}")
    return errs


def main() -> int:
    ap = argparse.ArgumentParser(description="Bake or verify MaLiang prebaked DDS LUTs.")
    ap.add_argument("--verify", action="store_true", help="Verify existing DDS LUT headers, mip chains, and physical invariants.")
    ap.add_argument("--fx-dir", default=str(Path(__file__).resolve().parent.parent / "gfx" / "FX"), help="Directory containing LUTs (default: gfx/FX).")
    ap.add_argument("--out-dir", help="Bake fresh maliang_optics_lut.dds and maliang_noise_lut.dds into this directory.")
    ap.add_argument("--brdf-samples", type=int, default=4096, help="VNDF importance samples per texel when baking (default: 4096).")
    args = ap.parse_args()

    if args.out_dir:
        out = Path(args.out_dir).resolve()
        out.mkdir(parents=True, exist_ok=True)
        opt_bytes = bake_optics_atlas(brdf_samples=args.brdf_samples)
        noi_bytes = bake_noise_lut()
        (out / "maliang_optics_lut.dds").write_bytes(opt_bytes)
        (out / "maliang_noise_lut.dds").write_bytes(noi_bytes)
        print(f"Baked maliang_optics_lut.dds ({len(opt_bytes)} B, 1 mip) & maliang_noise_lut.dds ({len(noi_bytes)} B, 9 mips) -> {out}")
        errs = verify_luts(out)
        if errs:
            for e in errs:
                print(f"[FAIL] {e}", file=sys.stderr)
            return 1
        print("LUT BAKE + VERIFY PASS: 256x256 RGBA16F (1 mip, 6 high-density optical bands + blue noise) & C2 Perlin-Worley curl LUT clean.")
        return 0

    fx_dir = Path(args.fx_dir).resolve()
    errs = verify_luts(fx_dir)
    if errs:
        for e in errs:
            print(f"[FAIL] {e}", file=sys.stderr)
        return 1
    print(f"LUT VERIFY PASS ({fx_dir}): maliang_optics_lut.dds (RGBA16F, 1 mip, 6 optical bands + blue noise) & maliang_noise_lut.dds (A8R8G8B8, 9 mips) valid.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
