#!/usr/bin/env python3
"""
Standalone Zero-Proprietary Shader Compilation & SPIR-V Validation Matrix for MaLiang Shader.
Compiles MaLiang shaders against tests/mock_fx/ using DXC (SM 6.0) and optionally
DXC SPIR-V (-spirv) + spirv-val (Vulkan 1.1) — runs in GitHub Actions CI without game installs.
"""

from __future__ import annotations

import argparse
import concurrent.futures
import shutil
import subprocess
import sys
import tempfile
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MOCK_FX = ROOT / "tests" / "mock_fx"
FX_DIR = ROOT / "gfx" / "FX"
sys.path.insert(0, str(ROOT / "tools"))
import maliang as ml  # noqa: E402

CORE_EFFECTS = [
    "maliang_silk",
    "maliang_silk_dqs",
    "maliang_silk_coa_varied",
    "maliang_skin",
    "maliang_hair",
    "maliang_eye",
    "maliang_velvet",
    "maliang_feather_irid",
    "maliang_teeth",
    "maliang_jade",
    "maliang_bronze_lacquer",
    "maliang_court_pbr",
    "maliang_relief_pom",
    "maliang_snow_armor",
    "maliang_porcelain_crackle",
    "maliang_neural_brocade",
    "maliang_vfx_volumetric_cloud",
    "maliang_vfx_blackhole_core",
    "maliang_vfx_saber_blade",
    "maliang_vfx_plexus_astral_nodes",
    "maliang_vfx_plexus_astral_edges",
    "maliang_vfx_plexus_astral_facets",
    "maliang_vfx_vat_cloth",
    "maliang_vfx_ray_banner",
    "maliang_vfx_geo_hopf",
    "maliang_vfx_particles_calm",
    "maliang_vfx_mir_surface",
    "maliang_vfx_scroll_unroll",
    "maliang_vfx_shatter",
]

PERMUTATIONS = [
    ("static_bare", ["ML_TEST_NO_DEFAULT_MESH_DEFINES"]),
    ("skinned_2", ["ML_TEST_NO_DEFAULT_MESH_DEFINES", "PDX_MESH_SKINNED 2", "PDX_MESH_UV1", "PDX_MESH_TANGENTS"]),
    ("skinned_4", ["ML_TEST_NO_DEFAULT_MESH_DEFINES", "PDX_MESH_SKINNED 4", "PDX_MESH_UV1", "PDX_MESH_TANGENTS"]),
    ("engine_vic3", ["MALIANG_ENGINE_VIC3"]),
    ("engine_eu5", ["MALIANG_ENGINE_EU5"]),
]


def _find_dxc() -> Path:
    found = shutil.which("dxc")
    if found:
        return Path(found)
    _, comp = ml._find_hlsl_compiler("dxc")
    return comp


def _build_entry_sig(stage: str, in_st: str, out_st: str) -> tuple[str, str]:
    if stage == "VertexShader":
        return f"{out_st} main( {in_st} Input )", "vs_6_0"
    if out_st == "PDX_COLOR":
        return f"float4 main( {in_st} Input, bool PDX_IsFrontFace : SV_IsFrontFace ) : SV_Target", "ps_6_0"
    if out_st == "void":
        return f"void main( {in_st} Input )", "ps_6_0"
    return f"{out_st} main( {in_st} Input, bool PDX_IsFrontFace : SV_IsFrontFace )", "ps_6_0"


def _compile_job(dxc: Path, spirv_val: Path | None, do_spirv: bool, td: Path, tag: str, prof: str, src: str) -> tuple[str, bool, str]:
    hf = td / f"{tag}.hlsl"
    hf.write_text(src, encoding="utf-8")
    r = subprocess.run([str(dxc), "-T", prof, "-E", "main", "-Fo", str(td / f"{tag}.dxil"), str(hf)], capture_output=True, text=True)
    if r.returncode != 0:
        errs = [l for l in (r.stderr + "\n" + r.stdout).splitlines() if "error" in l.lower()]
        return tag, False, "DXIL: " + (" | ".join(errs[:3]) or r.stderr[:240])
    if do_spirv:
        spv = td / f"{tag}.spv"
        r2 = subprocess.run(
            [str(dxc), "-spirv", "-fspv-target-env=vulkan1.1", "-T", prof, "-E", "main", "-Fo", str(spv), str(hf)],
            capture_output=True,
            text=True,
        )
        if r2.returncode != 0:
            errs = [l for l in (r2.stderr + "\n" + r2.stdout).splitlines() if "error" in l.lower()]
            return tag, False, "SPIRV: " + (" | ".join(errs[:3]) or r2.stderr[:240])
        if spirv_val is not None:
            r3 = subprocess.run([str(spirv_val), "--target-env", "vulkan1.1", str(spv)], capture_output=True, text=True)
            if r3.returncode != 0:
                return tag, False, "spirv-val: " + (r3.stderr or r3.stdout).strip()[:240]
    return tag, True, ""


def run_matrix(compile_all: bool = False, do_spirv: bool = False) -> int:
    dxc = _find_dxc()
    sv_bin = shutil.which("spirv-val")
    spirv_val = Path(sv_bin) if sv_bin else None
    t0 = time.time()
    jobs: list[tuple[str, str, str]] = []

    # 1. CoreEffects (or all 229 Effects) in maliang.shader
    main_shader = FX_DIR / "maliang.shader"
    effects = ml.parse_effects(main_shader)
    targets = list(effects.keys()) if compile_all else [e for e in CORE_EFFECTS if e in effects]
    for stage in ("VertexShader", "PixelShader"):
        pre, mcs = ml._flatten_pdxfx_stage("ck3", FX_DIR, MOCK_FX, stage, main_shader)
        for en in targets:
            eff = effects[en]
            mc = eff.get(stage)
            if not mc or mc not in mcs:
                continue
            in_st, out_st, body = mcs[mc]
            sig, prof = _build_entry_sig(stage, in_st, out_st)
            defs = "\n".join(f"#define {d}" for d in eff["defines"])
            jobs.append((f"main__{en}__{stage[:2]}", prof, defs + "\n" + pre + "\n" + body.replace("PDX_MAIN", sig) + "\n"))

        # 2. Define permutation matrix on silk + vol_cloud
        for en in ("maliang_silk", "maliang_vfx_volumetric_cloud"):
            eff = effects[en]
            mc = eff.get(stage)
            if not mc or mc not in mcs:
                continue
            in_st, out_st, body = mcs[mc]
            sig, prof = _build_entry_sig(stage, in_st, out_st)
            for pname, pdefs in PERMUTATIONS:
                defs = "\n".join(f"#define {d}" for d in (pdefs + eff["defines"]))
                jobs.append((f"perm__{pname}__{en}__{stage[:2]}", prof, defs + "\n" + pre + "\n" + body.replace("PDX_MAIN", sig) + "\n"))

    # 3. All modular shaders + all standalone presets (first Effect VS+PS each)
    extra_shaders = sorted((ROOT / "presets" / "modules").glob("*.shader")) + sorted((ROOT / "presets").glob("*.shader"))
    for sp in extra_shaders:
        peffs = ml.parse_effects(sp)
        if not peffs:
            continue
        first_en = next(iter(peffs))
        eff = peffs[first_en]
        for stage in ("VertexShader", "PixelShader"):
            pre, mcs = ml._flatten_pdxfx_stage("ck3", FX_DIR, MOCK_FX, stage, sp)
            mc = eff.get(stage)
            if not mc or mc not in mcs:
                continue
            in_st, out_st, body = mcs[mc]
            sig, prof = _build_entry_sig(stage, in_st, out_st)
            defs = "\n".join(f"#define {d}" for d in eff["defines"])
            jobs.append((f"extra__{sp.stem}__{first_en}__{stage[:2]}", prof, defs + "\n" + pre + "\n" + body.replace("PDX_MAIN", sig) + "\n"))

    with tempfile.TemporaryDirectory() as td:
        td_p = Path(td)
        with concurrent.futures.ThreadPoolExecutor(max_workers=8) as ex:
            futs = [ex.submit(_compile_job, dxc, spirv_val, do_spirv, td_p, tag, prof, src) for tag, prof, src in jobs]
            results = [f.result() for f in futs]

    fails = [r for r in results if not r[1]]
    dt = time.time() - t0
    mode = "DXIL SM60 + SPIR-V" + (" + spirv-val" if spirv_val else "") if do_spirv else "DXIL SM60"
    print(f"[MOCK MATRIX {mode}] {len(results)} shader stages compiled in {dt:.2f}s | PASS={len(results)-len(fails)} | FAIL={len(fails)}")
    for tag, _, msg in fails[:20]:
        print(f"  FAIL {tag}: {msg}")
    return 1 if fails else 0


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description="Compile MaLiang shaders against tests/mock_fx/ with DXC (and optional SPIR-V).")
    ap.add_argument("--all", action="store_true", help="Compile all 229 Effects in maliang.shader")
    ap.add_argument("--spirv", action="store_true", help="Also compile Vulkan 1.1 SPIR-V and run spirv-val if available")
    args = ap.parse_args()
    raise SystemExit(run_matrix(compile_all=args.all, do_spirv=args.spirv))
