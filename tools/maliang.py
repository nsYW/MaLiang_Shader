#!/usr/bin/env python3
"""
MaLiang Shader CLI (Zero-Dependency Python 3 Stdlib)
- Single source of truth: parses live Effects from maliang.shader and live knobs from maliang_user_config.fxh.
- Generates zero-comment, PDXFX-canonical local-override .shader files (ML_OV_*), updates global configs,
  installs Track A + engine bridges (CK3 / Vic3 / EU5), dynamically builds/removes Track B vanilla patches
  directly from local game installs, and audits shader/preset/override integrity.
"""

from __future__ import annotations

import argparse
import difflib
import re
import shutil
import subprocess
import sys
import tempfile
from decimal import Decimal, InvalidOperation
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import maliang_patcher as patcher  # noqa: E402
import maliang_install as installer  # noqa: E402
import maliang_mesh_packer as mesh_packer  # noqa: E402

ALIASES = {
    "silk": "maliang_silk",
    "silk_dyn": "maliang_silk_dyn",
    "jade": "maliang_jade",
    "bronze": "maliang_bronze_lacquer",
    "scale": "maliang_mythic_scale",
    "hair": "maliang_hair",
    "skin": "maliang_skin",
    "eye": "maliang_eye",
    "velvet": "maliang_velvet",
    "feather": "maliang_feather_irid",
    "teeth": "maliang_teeth",
    "court": "maliang_court_pbr",
    "flame": "maliang_vfx_flame_tongue_body",
    "flame_hand": "maliang_vfx_flame_tongue_hand",
    "flame_torch": "maliang_vfx_flame_tongue_torch",
    "vortex": "maliang_vfx_vortex_taiji_batch",
    "cyclone": "maliang_vfx_vortex_cyclone_batch",
    "plexus_nodes": "maliang_vfx_plexus_astral_nodes",
    "plexus_edges": "maliang_vfx_plexus_astral_edges",
    "plexus_facets": "maliang_vfx_plexus_astral_facets",
    "form": "maliang_vfx_form_mandala",
    "form_silk": "maliang_vfx_form_silk",
    "blackhole": "maliang_vfx_blackhole_stream",
    "getcolor": "maliang_vfx_getcolor_3d",
    "bezier": "maliang_vfx_pbr3d_bezier",
    "slicer": "maliang_vfx_pbr3d_slicer",
    "mist": "maliang_vfx_mist_radial_alpha",
    "particles": "maliang_vfx_particles_calm",
    "brocade": "maliang_neural_brocade",
    "gauze": "maliang_silk_gauze",
    "dissolve": "maliang_vfx_dissolve_burn",
    "dissolve_jade": "maliang_vfx_dissolve_jade",
    "statue_gold": "maliang_statue_gold",
    "statue_jade": "maliang_statue_jade",
    "terracotta": "maliang_statue_terracotta",
    "frost": "maliang_frost_body",
    "ember": "maliang_ember_body",
    "vat_cloth": "maliang_vfx_vat_cloth",
    "pom": "maliang_relief_pom",
    "court_hex": "maliang_court_hex_pbr",
    "silk_dqs": "maliang_silk_dqs",
    "ink_outline": "maliang_ink_outline",
    "saber": "maliang_vfx_saber_blade",
    "saber_thunder": "maliang_vfx_saber_thunder",
    "tao": "maliang_vfx_tao_knot",
    "mir": "maliang_vfx_mir_surface",
    "shine": "maliang_vfx_shine_rays",
    "scroll": "maliang_vfx_scroll_unroll",
    "shatter": "maliang_vfx_shatter",
    "reassemble": "maliang_vfx_shatter_reassemble",
    "wet_bronze": "maliang_wet_bronze",
    "wet_silk": "maliang_wet_silk",
    "masonry_aa": "maliang_court_masonry_aa",
    "ray_banner": "maliang_vfx_ray_banner",
    "porcelain": "maliang_porcelain_ge",
    "tenmoku": "maliang_yohen_tenmoku",
    "lantern": "maliang_lantern_thin",
    "guofeng": "maliang_guofeng_ink",
    "cel": "maliang_cel_toon",
    "cel_hair": "maliang_cel_hair",
    "snow_armor": "maliang_snow_armor",
    "dust_statue": "maliang_dust_statue",
    "gyroid_jade": "maliang_gyroid_jade",
    "woodblock": "maliang_woodblock_print",
    "heraldry": "maliang_crisp_heraldry",
    "flow_silk": "maliang_flow_silk",
    "hex_shield": "maliang_hex_shield",
    "holo_glitch": "maliang_holo_glitch",
    "page_curl": "maliang_page_curl",
    "barr_banner": "maliang_barr_banner",
    "pga_relic": "maliang_pga_relic",
    "liquid": "maliang_vfx_liquid_vessel",
    "interior": "maliang_vfx_interior_room",
    "gem_fire": "maliang_vfx_gem_fire",
    "pocket_universe": "maliang_vfx_pocket_universe",
    "optical_flare": "maliang_vfx_optical_flare",
    "droste": "maliang_vfx_droste_runes",
    "hopf": "maliang_vfx_hopf_cage",
    "hyperbolic": "maliang_vfx_hyperbolic_mirror",
    "goursat": "maliang_vfx_goursat_crystal",
    "volumetric_cloud": "maliang_vfx_volumetric_cloud",
    "vol_cloud": "maliang_vfx_volumetric_cloud",
    "vol_gold": "maliang_vfx_volumetric_cloud_gold",
    "vol_ziqi": "maliang_vfx_volumetric_cloud_ziqi",
    "vol_ink": "maliang_vfx_volumetric_cloud_ink",
    "vol_body": "maliang_vfx_volumetric_cloud_body",
    "vol_vortex": "maliang_vfx_volumetric_cloud_vortex",
}

TRACK_B_PREFIXES = ("ML_CFG_BLOOM_", "ML_CFG_VANILLA_", "ML_CFG_WATER_", "ML_CFG_GRADE_")

GRADE_PRESETS: dict[str, tuple[str, dict[str, str]]] = {
    "neutral": (
        "Reset all 3D color grading knobs to neutral pass-through",
        {
            "GRADE_STRENGTH": "1.00", "GRADE_EXPOSURE": "0.00", "GRADE_CONTRAST": "1.00",
            "GRADE_SHADOW_LIFT": "0.00", "GRADE_HIGHLIGHT_ROLL": "0.00", "GRADE_SATURATION": "1.00",
            "GRADE_VIBRANCE": "0.00", "GRADE_TEMPERATURE": "0.00", "GRADE_TINT": "0.00",
            "GRADE_SPLIT_TONE": "0.00", "GRADE_VIGNETTE": "0.00", "GRADE_AGX": "0.00",
        },
    ),
    "ancient_scroll": (
        "Warm bronze-gold Chinese scroll look with AgX red/gold rolloff & shadow rescue",
        {
            "GRADE_STRENGTH": "1.00", "GRADE_EXPOSURE": "0.06", "GRADE_CONTRAST": "1.04",
            "GRADE_SHADOW_LIFT": "0.26", "GRADE_HIGHLIGHT_ROLL": "0.18", "GRADE_SATURATION": "1.02",
            "GRADE_VIBRANCE": "0.18", "GRADE_TEMPERATURE": "0.12", "GRADE_TINT": "0.02",
            "GRADE_SPLIT_TONE": "0.24", "GRADE_VIGNETTE": "0.14", "GRADE_AGX": "0.45",
        },
    ),
    "ink_celadon": (
        "Crisp cool-jade ink painting tone with clean shadow separation",
        {
            "GRADE_STRENGTH": "1.00", "GRADE_EXPOSURE": "0.05", "GRADE_CONTRAST": "1.08",
            "GRADE_SHADOW_LIFT": "0.22", "GRADE_HIGHLIGHT_ROLL": "0.24", "GRADE_SATURATION": "0.94",
            "GRADE_VIBRANCE": "0.20", "GRADE_TEMPERATURE": "-0.10", "GRADE_TINT": "-0.08",
            "GRADE_SPLIT_TONE": "0.34", "GRADE_VIGNETTE": "0.16", "GRADE_AGX": "0.35",
        },
    ),
    "cinematic_warm": (
        "Filmic AgX warm-gold highlights & cool slate shadows (palace drama)",
        {
            "GRADE_STRENGTH": "1.00", "GRADE_EXPOSURE": "0.04", "GRADE_CONTRAST": "1.10",
            "GRADE_SHADOW_LIFT": "0.24", "GRADE_HIGHLIGHT_ROLL": "0.22", "GRADE_SATURATION": "1.04",
            "GRADE_VIBRANCE": "0.14", "GRADE_TEMPERATURE": "0.16", "GRADE_TINT": "0.00",
            "GRADE_SPLIT_TONE": "0.42", "GRADE_VIGNETTE": "0.24", "GRADE_AGX": "0.65",
        },
    ),
    "crisp_daylight": (
        "Clean high-clarity natural daylight with shadow recovery",
        {
            "GRADE_STRENGTH": "1.00", "GRADE_EXPOSURE": "0.10", "GRADE_CONTRAST": "1.03",
            "GRADE_SHADOW_LIFT": "0.28", "GRADE_HIGHLIGHT_ROLL": "0.15", "GRADE_SATURATION": "1.02",
            "GRADE_VIBRANCE": "0.22", "GRADE_TEMPERATURE": "0.02", "GRADE_TINT": "0.00",
            "GRADE_SPLIT_TONE": "0.08", "GRADE_VIGNETTE": "0.00", "GRADE_AGX": "0.25",
        },
    ),
    "dark_rescue": (
        "Zero-tint pure shadow toe rescue for dark halls & black fabrics",
        {
            "GRADE_STRENGTH": "1.00", "GRADE_EXPOSURE": "0.06", "GRADE_CONTRAST": "1.00",
            "GRADE_SHADOW_LIFT": "0.38", "GRADE_HIGHLIGHT_ROLL": "0.12", "GRADE_SATURATION": "1.00",
            "GRADE_VIBRANCE": "0.08", "GRADE_TEMPERATURE": "0.00", "GRADE_TINT": "0.00",
            "GRADE_SPLIT_TONE": "0.00", "GRADE_VIGNETTE": "0.00", "GRADE_AGX": "0.00",
        },
    ),
}
EFFECT_FIELDS = ("VertexShader", "PixelShader", "BlendState", "RasterizerState", "DepthStencilState")
HELPER_SIG_RE = re.compile(
    r"\b(?:void|bool|int|uint|float[234]?|float3x3|float4x4|SMaliangSlab|PS_MALIANG_OUT|VS_OUTPUT_PDXMESHPORTRAIT)\s+(Maliang\w+)\s*\([^)]*\)\s*\{",
    re.S,
)


def repo_root() -> Path:
    return Path(__file__).resolve().parent.parent


MOD_MODULES = {
    "pbr": "maliang_pbr.shader",
    "volumetric": "maliang_vfx_volumetric.shader",
    "particles": "maliang_vfx_particles.shader",
    "procedural": "maliang_vfx_procedural.shader",
}


def resolve_fx_dir(arg_fx_dir: str | None, *, modular: bool = False) -> Path:
    if arg_fx_dir:
        root = Path(arg_fx_dir).resolve()
        cands = [root, root / "gfx/FX", root / "loading_screen/gfx/FX"]
    else:
        cands = [repo_root() / "gfx/FX", Path.cwd() / "gfx/FX"]
    for path in cands:
        if (path / "maliang.shader").is_file() or (modular and (path / "maliang/maliang_user_config.fxh").is_file()):
            return path
    required = "MaLiang core" if modular else "maliang.shader"
    raise SystemExit(f"Error: {required} not found (checked {', '.join(str(c) for c in cands)}).")


def installed_effects(fx_dir: Path) -> dict[str, dict]:
    effects = {}
    for name in ("maliang.shader", *MOD_MODULES.values()):
        if (fx_dir / name).is_file():
            effects.update(parse_effects(fx_dir / name))
    return effects


def extract_brace_block(txt: str, start: int) -> tuple[str, int]:
    s, e = patcher.extract_brace_span(txt, start)
    return txt[s:e], e + 1


def parse_knobs(cfg_path: Path) -> list[dict]:
    knobs: list[dict] = []
    seen_files: set[Path] = set()
    seen_names: set[str] = set()

    def scan_file(p: Path) -> None:
        rp = p.resolve()
        if rp in seen_files or not p.exists():
            return
        seen_files.add(rp)
        txt = p.read_text(encoding="utf-8")
        inc_m = re.search(r"Includes\s*=\s*\{([^}]*)\}", txt, re.S)
        if inc_m:
            fx_root = p.parent.parent if p.parent.name == "maliang" else p.parent
            for inc in re.findall(r'"([^"]+)"', inc_m.group(1)):
                scan_file(fx_root / inc)
        for m in re.finditer(r"^\s*#define\s+(ML_CFG_\w+)\s+([^\s]+)\s*$", txt, re.M):
            name, val = m.group(1), m.group(2)
            if name.endswith("_INCLUDED") or name in seen_names:
                continue
            seen_names.add(name)
            knobs.append({"name": name, "short": name[7:], "ov": None, "kind": "macro", "type": "int", "default": val, "file": p})
        pat = re.compile(
            r"#ifdef\s+(ML_OV_\w+)\s+static\s+const\s+(float3|float|int)\s+(ML_CFG_\w+)\s*=\s*\1;\s+"
            r"#else\s+static\s+const\s+\2\s+\3\s*=\s*([^;]+);\s+#endif",
            re.S,
        )
        for m in pat.finditer(txt):
            ov, typ, name, val = m.group(1), m.group(2), m.group(3), m.group(4).strip()
            if name in seen_names:
                continue
            seen_names.add(name)
            knobs.append({"name": name, "short": name[7:], "ov": ov, "kind": "const", "type": typ, "default": val, "file": p})

    scan_file(cfg_path)
    return knobs


def minimal_includes_for_effects(fx_dir: Path, effs: list[dict]) -> list[str]:
    vs_ps = set()
    for e in effs:
        if e.get("VertexShader"):
            vs_ps.add(e["VertexShader"])
        if e.get("PixelShader"):
            vs_ps.add(e["PixelShader"])
    needs_form = any(x in vs_ps for x in ("VS_maliang_form", "VS_maliang_blackhole_stream", "VS_maliang_getcolor", "PS_maliang_form", "PS_maliang_blackhole_core", "PS_maliang_blackhole_stream", "PS_maliang_getcolor"))
    needs_plexus = any(x in vs_ps for x in ("VS_maliang_plexus_nodes", "VS_maliang_plexus_edges", "VS_maliang_plexus_facets", "VS_maliang_aux_burst", "VS_maliang_trail", "PS_maliang_plexus_nodes", "PS_maliang_plexus_edges", "PS_maliang_plexus_facets", "PS_maliang_aux_burst", "PS_maliang_trail"))
    needs_particles = any(x in vs_ps for x in ("VS_maliang_billboard", "VS_maliang_orbit_quad", "VS_maliang_vortex", "PS_maliang_vol_puff", "PS_maliang_sprite", "PS_maliang_comet", "PS_maliang_vortex"))
    needs_vfx_spec = any(x in vs_ps for x in (
        "VS_maliang_lightning", "VS_maliang_vortex_shell", "VS_maliang_flame_tongue", "VS_maliang_vol_proxy",
        "PS_maliang_vfx_3d", "PS_maliang_uv_fx", "PS_maliang_veil_cloud", "PS_maliang_lightning", "PS_maliang_eye_vfx",
        "PS_maliang_turb_vortex", "PS_maliang_vortex_ribbon", "PS_maliang_constellation", "PS_maliang_godrays",
        "PS_maliang_ritual_ripple", "PS_maliang_flame_tongue", "PS_maliang_saber_blade", "PS_maliang_mir_surface",
        "PS_maliang_shine_rays", "PS_maliang_ray_banner", "PS_maliang_liquid_vessel", "PS_maliang_interior_room",
        "PS_maliang_gem_fire", "PS_maliang_pocket_universe", "PS_maliang_optical_flare", "PS_maliang_sacred_geometry",
        "PS_maliang_vol_cloud",
    ))
    needs_materials = needs_vfx_spec or any(x in vs_ps for x in ("PS_maliang_pbr", "PS_maliang_shadow_clip", "PS_maliang_court_selection"))
    needs_lighting = needs_materials or needs_particles
    needs_dynamics = needs_materials or needs_particles or any(x in vs_ps for x in (
        "VS_maliang_standard", "VS_maliang_shadow", "VS_maliang_shadow_clip", "VS_maliang_mesh_anim",
        "VS_maliang_mesh_anim_shadow", "VS_maliang_ribbon", "VS_maliang_tao_knot", "VS_maliang_tao_knot_shadow", "VS_maliang_mir_surface",
    ))
    needs_vfx_cfg = needs_form or needs_plexus or needs_particles or needs_vfx_spec
    needs_physics = needs_vfx_cfg
    needs_primitives = needs_plexus

    incs = ["maliang/maliang_cfg_pbr.fxh"]
    if needs_vfx_cfg:
        incs.append("maliang/maliang_cfg_vfx.fxh")
    incs.extend([
        "maliang/maliang_vanilla_core.fxh",
        "maliang/maliang_platform.fxh",
        "maliang/maliang_states.fxh",
        "maliang/maliang_math.fxh",
        "maliang/maliang_atoms.fxh",
    ])
    if needs_physics:
        incs.append("maliang/maliang_physics.fxh")
    if needs_dynamics:
        incs.append("maliang/maliang_skinning.fxh")
        incs.append("maliang/maliang_dynamics.fxh")
    if needs_lighting:
        incs.append("maliang/maliang_lighting.fxh")
    if needs_materials:
        incs.append("maliang/maliang_materials.fxh")
    if needs_particles:
        incs.append("maliang/maliang_particles.fxh")
    if needs_vfx_spec:
        incs.append("maliang/maliang_vfx_special.fxh")
    if needs_primitives:
        incs.append("maliang/maliang_primitives.fxh")
    if needs_plexus:
        incs.append("maliang/maliang_plexus.fxh")
    if needs_form:
        incs.append("maliang/maliang_form.fxh")
    return [i for i in incs if (fx_dir / i).exists()]


def parse_shader_includes(shader_path: Path) -> list[str]:
    m = re.search(r"Includes\s*=\s*\{([^}]*)\}", shader_path.read_text(encoding="utf-8"), re.S)
    if not m:
        raise SystemExit(f"Error: no Includes block found in {shader_path}")
    return re.findall(r'"([^"]+)"', m.group(1))


def parse_effects(shader_path: Path, *, text: str | None = None) -> dict[str, dict]:
    txt = shader_path.read_text(encoding="utf-8") if text is None else text
    effects = {}
    for m in re.finditer(r"\bEffect\s+(\w+)\s*\{", txt):
        name = m.group(1)
        body, _ = extract_brace_block(txt, m.end())
        eff: dict = {"name": name, "defines": []}
        for field in EFFECT_FIELDS:
            fm = re.search(rf'\b{field}\s*=\s*"([^"]+)"', body)
            if fm:
                eff[field] = fm.group(1)
        dm = re.search(r"\bDefines\s*=\s*\{([^}]*)\}", body, re.S)
        if dm:
            eff["defines"] = re.findall(r'"([^"]+)"', dm.group(1))
        effects[name] = eff
    return effects


def collect_shader_symbols(fxh_files: list[Path]) -> tuple[set[str], set[str], set[str], dict[str, str]]:
    valid_vs: set[str] = {"VertexPdxMeshStandardShadow"}
    valid_ps: set[str] = {"PixelPdxMeshStandardShadow"}
    valid_states: set[str] = set()
    bodies: dict[str, str] = {}
    for p in fxh_files:
        txt = p.read_text(encoding="utf-8")
        for m in re.finditer(r"\bMainCode\s+(\w+)\s*\{", txt):
            name = m.group(1)
            body, _ = extract_brace_block(txt, m.end())
            bodies[name] = body
            if name.startswith("VS_"):
                valid_vs.add(name)
            elif name.startswith("PS_"):
                valid_ps.add(name)
        for m in HELPER_SIG_RE.finditer(txt):
            body, _ = extract_brace_block(txt, m.end())
            bodies[m.group(1)] = body
        for m in re.finditer(r"(?:BlendState|RasterizerState|DepthStencilState)\s+(\w+)", txt):
            valid_states.add(m.group(1))
    return valid_vs, valid_ps, valid_states, bodies


def _prune_inactive_ifdefs(body: str, active_defs: set[str]) -> str:
    """Prune trivially inactive #ifdef/#elif/#else branches controlled by MALIANG_* feature macros."""
    lines = body.splitlines()
    out: list[str] = []
    # Stack entries: (parent_active, cur_active, any_taken, trackable)
    stack: list[tuple[bool, bool, bool, bool]] = []

    def eval_cond(expr: str) -> bool | None:
        # Evaluate simple MALIANG_* defined(...) / !defined(...) expressions
        toks = re.findall(r"MALIANG_\w+", expr)
        if not toks or any(k in expr for k in ("PDX_", "VARIATIONS_", "COA_", "ENABLE_", "ML_CFG_", "ML_OV_")):
            return None
        py_expr = expr
        py_expr = re.sub(r"defined\s*\(\s*(\w+)\s*\)", lambda m: "True" if m.group(1) in active_defs else "False", py_expr)
        py_expr = re.sub(r"\b(MALIANG_\w+)\b", lambda m: "True" if m.group(1) in active_defs else "False", py_expr)
        py_expr = py_expr.replace("&&", " and ").replace("||", " or ").replace("!", " not ")
        if not re.fullmatch(r"[\s()TrueFalseandornot]+", py_expr):
            return None
        try:
            return bool(eval(py_expr, {"__builtins__": {}}, {}))
        except Exception:
            return None

    for line in lines:
        s = line.strip()
        parent_on = all(st[1] for st in stack)
        if s.startswith("#ifdef "):
            mac = s.split()[1]
            if mac.startswith("MALIANG_"):
                cond = mac in active_defs
                stack.append((parent_on, parent_on and cond, cond, True))
            else:
                stack.append((parent_on, parent_on, True, False))
            continue
        if s.startswith("#ifndef "):
            mac = s.split()[1]
            if mac.startswith("MALIANG_"):
                cond = mac not in active_defs
                stack.append((parent_on, parent_on and cond, cond, True))
            else:
                stack.append((parent_on, parent_on, True, False))
            continue
        if s.startswith("#if "):
            ev = eval_cond(s[4:].strip())
            if ev is not None:
                stack.append((parent_on, parent_on and ev, ev, True))
            else:
                stack.append((parent_on, parent_on, True, False))
            continue
        if s.startswith("#elif "):
            if stack:
                p_on, _, taken, track = stack.pop()
                if track:
                    ev = eval_cond(s[6:].strip())
                    if ev is None:
                        stack.append((p_on, p_on and (not taken), True, False))
                    else:
                        cur = p_on and (not taken) and ev
                        stack.append((p_on, cur, taken or ev, True))
                else:
                    stack.append((p_on, p_on, True, False))
            continue
        if s.startswith("#else"):
            if stack:
                p_on, _, taken, track = stack.pop()
                if track:
                    stack.append((p_on, p_on and (not taken), True, True))
                else:
                    stack.append((p_on, p_on, True, False))
            continue
        if s.startswith("#endif"):
            if stack:
                stack.pop()
            continue
        if parent_on:
            out.append(line)
    return "\n".join(out)


def reachable_knobs(eff: dict, bodies: dict[str, str]) -> set[str]:
    active_defs = {d.split()[0] for d in eff.get("defines", [])}
    seen: set[str] = set()
    stack = [eff[k] for k in ("VertexShader", "PixelShader") if k in eff]
    found: set[str] = set()
    while stack:
        cur = stack.pop()
        if cur in seen or cur not in bodies:
            continue
        seen.add(cur)
        body = _prune_inactive_ifdefs(bodies[cur], active_defs)
        found.update(re.findall(r"\bML_CFG_\w+\b", body))
        for callee in re.findall(r"\b(Maliang\w+)\s*\(", body):
            if callee not in seen:
                stack.append(callee)
    return found


def resolve_knob(key: str, knob_map: dict[str, dict]) -> dict:
    raw = key.strip().upper()
    for cand in (raw, f"ML_CFG_{raw}", raw.replace("ML_OV_", "ML_CFG_")):
        if cand in knob_map:
            return knob_map[cand]
    sugg = difflib.get_close_matches(raw.replace("ML_CFG_", "").replace("ML_OV_", ""), [k["short"] for k in knob_map.values()], n=4)
    raise SystemExit(f"Error: unknown knob '{key}'." + (f" Did you mean: {', '.join(sugg)}?" if sugg else ""))


def format_hlsl_val(val_str: str, typ: str, default_str: str = "") -> str:
    def number(raw: str) -> Decimal:
        try:
            value = Decimal(raw.removesuffix("f").removesuffix("F"))
        except InvalidOperation:
            raise SystemExit(f"Error: expected {typ} value, got '{val_str}'")
        if not value.is_finite():
            raise SystemExit(f"Error: expected a finite {typ}, got '{val_str}'")
        return value

    def literal(value: Decimal, places: int) -> str:
        if value and not Decimal("1e-45") <= value.copy_abs() <= Decimal("3.402823466e38"):
            raise SystemExit(f"Error: float outside the HLSL range: '{val_str}'")
        # Keep the old minimum precision without rounding smaller amplitudes to zero.
        exact = format(value.normalize(), "f")
        if len(exact.partition(".")[2]) < places:
            exact = format(value, f".{places}f")
        return exact + "f"

    s = val_str.strip()
    if typ == "float3":
        if s.startswith("#") and len(s) in (4, 7):
            hx = s[1:]
            if len(hx) == 3:
                hx = "".join(c * 2 for c in hx)
            try:
                rgb = [((int(hx[i:i + 2], 16) / 255.0) ** 2.2) for i in (0, 2, 4)]
            except ValueError:
                raise SystemExit(f"Error: invalid hex color '{val_str}'")
            return f"float3({rgb[0]:.3f}f,{rgb[1]:.3f}f,{rgb[2]:.3f}f)"
        inner = re.sub(r"^\s*float3\s*\(\s*|\s*\)\s*$", "", s)
        parts = [p.strip() for p in inner.split(",")]
        if len(parts) != 3:
            raise SystemExit(f"Error: expected float3 value ('r,g,b', '#RRGGBB', or 'float3(r,g,b)'), got '{val_str}'")
        return "float3(" + ",".join(literal(number(p), 3) for p in parts) + ")"
    num = number(s)
    if typ == "int":
        if not -2147483648 <= num <= 2147483647:
            raise SystemExit(f"Error: int outside the HLSL range: '{val_str}'")
        return str(round(num))
    return literal(num, 1 if re.search(r"\.\d{3,}f?$", default_str) else 2)


def parse_kv_pairs(pairs: list[str] | None) -> list[tuple[str, str]]:
    out = []
    for item in pairs or []:
        if "=" not in item:
            raise SystemExit(f"Error: expected KEY=VALUE, got '{item}'")
        k, v = item.split("=", 1)
        out.append((k.strip(), v.strip()))
    return out


def render_effect_block(name: str, eff: dict, defines: list[str]) -> str:
    lines = [f"Effect {name}", "{"]
    for field in EFFECT_FIELDS:
        if field in eff:
            lines.append(f'\t{field} = "{eff[field]}"')
    if defines:
        lines.append("\tDefines = { " + " ".join(f'"{d}"' for d in defines) + " }")
    lines.append("}")
    return "\n".join(lines)


def update_config_text(cfg_text: str, updates: dict[str, tuple[str, str]]) -> str:
    out = cfg_text
    for name, (kind, fval) in updates.items():
        if kind == "macro":
            out, n = re.subn(rf"(^\s*#define\s+{re.escape(name)}\s+)[^\s]+(\s*$)", rf"\g<1>{fval}\g<2>", out, count=1, flags=re.M)
        else:
            pat = re.compile(rf"(#else\s+static\s+const\s+(?:float3|float|int)\s+{re.escape(name)}\s*=\s*)([^;]+)(;)", re.S)
            out, n = pat.subn(rf"\g<1>{fval}\g<3>", out, count=1)
        if n != 1:
            raise SystemExit(f"Error: failed to update {name}")
    return out


def apply_knob_updates(updates: dict[str, tuple[str, str]], knob_map: dict[str, dict], out_override: Path | None = None) -> list[Path]:
    by_file: dict[Path, dict[str, tuple[str, str]]] = {}
    for name, upd in updates.items():
        fp = knob_map[name]["file"]
        by_file.setdefault(fp, {})[name] = upd
    if out_override is not None and len(by_file) > 1:
        raise SystemExit("Error: -o/--output can only target a single config file; pass knobs from one domain or omit -o.")
    written: list[Path] = []
    for fp, f_upds in by_file.items():
        dst = out_override if out_override is not None else fp
        dst.parent.mkdir(parents=True, exist_ok=True)
        dst.write_text(update_config_text(fp.read_text(encoding="utf-8"), f_upds), encoding="utf-8", newline="\n")
        written.append(dst)
    return written


# ---------------- Subcommands ----------------

def cmd_list(args: argparse.Namespace) -> int:
    fx_dir = resolve_fx_dir(args.fx_dir, modular=True)
    q = (args.search or "").lower()
    grp = (args.group or "").upper()

    if args.what == "aliases":
        print(f"Short aliases ({len(ALIASES)}):")
        for k, v in sorted(ALIASES.items()):
            if not q or q in k.lower() or q in v.lower():
                print(f"  {k:16s} -> {v}")
        return 0

    if args.what == "effects":
        effects = installed_effects(fx_dir)
        names = [n for n in effects if not n.endswith("Shadow") and (not q or q in n.lower())]
        print(f"Effects in {fx_dir} ({len(names)} shown, excluding *Shadow):")
        for n in names:
            e = effects[n]
            sh = "+Shadow" if (n + "Shadow") in effects else ""
            print(f"  {n:38s} VS={e.get('VertexShader','-'):26s} PS={e.get('PixelShader','-'):24s} {sh}")
        return 0

    if args.what == "knobs":
        knobs = parse_knobs(fx_dir / "maliang" / "maliang_user_config.fxh")
        filtered = [k for k in knobs if (not grp or k["short"].startswith(grp)) and (not q or q in k["name"].lower() or q in (k["ov"] or "").lower())]
        print(f"Live knobs ({len(filtered)}/{len(knobs)}):")
        for k in filtered:
            print(f"  {k['short']:28s} {k['type']:5s} default={k['default']:8s} override={k['ov'] or '(global #define only)'}")
        return 0

    eff_dir = repo_root() / "presets"
    effs = sorted(eff_dir.glob("*.shader")) if eff_dir.exists() else []
    print(f"Per-effect local override presets ({len(effs)}):")
    for p in effs:
        print(f"  {p.stem:32s} effects={', '.join(parse_effects(p).keys())}")
    return 0


SHADOW_CLIP_DEFINES = {
    "MALIANG_IGN_GAUZE", "MALIANG_BURN_DISSOLVE", "MALIANG_DISSOLVE_ANIM",
    "MALIANG_DISSOLVE_JADE", "MALIANG_GYROID_CARVE", "MALIANG_SHADOW_ALPHA",
}


def companion_shadow(effect: dict, bodies: dict[str, str], template: dict | None = None) -> dict:
    """Synchronize geometry and cutouts before testing which overrides reach the shadow."""
    vertices = {
        "VS_maliang_standard": "VS_maliang_shadow",
        "VS_maliang_mesh_anim": "VS_maliang_mesh_anim_shadow",
        "VS_maliang_tao_knot": "VS_maliang_tao_knot_shadow",
    }
    if not template and effect.get("VertexShader") not in vertices:
        raise SystemExit(f"Error: no synchronized shadow for {effect.get('VertexShader')}.")
    shadow = dict(template) if template else {
        "VertexShader": vertices[effect["VertexShader"]],
        "PixelShader": "PixelPdxMeshStandardShadow",
        "RasterizerState": "maliang_shadow_rs",
        "defines": ["PDXMESH_DISABLE_DITHERED_OPACITY"],
    }
    main = {d.split()[0]: d for d in effect["defines"]}
    defs = {d.split()[0]: d for d in shadow["defines"]}
    shared = set(defs) | {"MALIANG_UV1_EMBED"}
    if effect["VertexShader"] == "VS_maliang_standard":
        shared.update(d for domain in COMPOSE_DOMAINS.values() for d in domain["shadow_defs"])
        shared.update(("PDX_MESH_BLENDSHAPES", "MALIANG_VAT_HDR", "MALIANG_VAT_DUAL_ROW"))
        if "MALIANG_CLOTH_DYN" in main:
            shared.add("MALIANG_MYTHIC_SCALE")
        if effect.get("BlendState") == "maliang_alpha_to_coverage":
            defs["MALIANG_SHADOW_ALPHA"] = "MALIANG_SHADOW_ALPHA"
            shared.update(("MALIANG_FEATHER", "MALIANG_FEATHER_FUR", "MALIANG_HAIR", "MALIANG_A2C_SHARPEN"))
        if SHADOW_CLIP_DEFINES.intersection(main.keys() | defs.keys()):
            shadow.update(VertexShader="VS_maliang_shadow_clip", PixelShader="PS_maliang_shadow_clip")
            defs.pop("PDXMESH_DISABLE_DITHERED_OPACITY", None)
            shared.discard("PDXMESH_DISABLE_DITHERED_OPACITY")
            shared.update(SHADOW_CLIP_DEFINES)
        else:
            shadow["VertexShader"] = "VS_maliang_shadow"
    elif effect["VertexShader"] == "VS_maliang_mesh_anim":
        shared.update((
            "MALIANG_VS_ARMILLARY", "MALIANG_VS_DRAGON", "MALIANG_VS_LEAF",
            "MALIANG_SLICER_POP", "MALIANG_BEZIER_PATH", "MALIANG_ORBIT_SPD",
            "MALIANG_BOB_AMP", "MALIANG_BOB_SPD", "MALIANG_LOTUS_BREATHE",
            "MALIANG_TWIST_DEFORM", "MALIANG_HAND_UP",
        ))
    defs.update((key, value) for key, value in main.items() if key in shared)
    shadow["defines"] = list(defs.values())
    reached = reachable_knobs(shadow, bodies)
    for key, value in main.items():
        if key.startswith("ML_OV_") and "ML_CFG_" + key[6:] in reached:
            defs[key] = value
    shadow["defines"] = list(defs.values())
    return shadow


def cmd_new(args: argparse.Namespace) -> int:
    fx_dir = resolve_fx_dir(args.fx_dir, modular=True)
    if not re.match(r"^[A-Za-z_]\w*$", args.name):
        raise SystemExit(f"Error: invalid Effect identifier '{args.name}'")

    effects = installed_effects(fx_dir)
    base_key = ALIASES.get(args.base.lower(), args.base)
    if base_key not in effects:
        sugg = difflib.get_close_matches(args.base, list(ALIASES) + list(effects), n=5)
        raise SystemExit(f"Error: unknown base effect '{args.base}'. Close matches: {', '.join(sugg)}")

    knobs = parse_knobs(fx_dir / "maliang" / "maliang_user_config.fxh")
    knob_map = {k["name"]: k for k in knobs}
    _, _, _, bodies = collect_shader_symbols(sorted((fx_dir / "maliang").glob("*.fxh")))

    base_eff = dict(effects[base_key])
    defines: list[str] = list(base_eff["defines"])

    def set_define(macro_name: str, macro_val: str | None) -> None:
        nonlocal defines
        defines = [d for d in defines if d.split()[0] != macro_name]
        defines.append(f"{macro_name} {macro_val}" if macro_val is not None else macro_name)

    for raw_def in args.define or []:
        parts = raw_def.strip().split(None, 1)
        if not parts or not re.fullmatch(r"[A-Za-z_]\w*", parts[0]):
            raise SystemExit(f"Error: invalid Define '{raw_def}'")
        set_define(parts[0], parts[1] if len(parts) > 1 else None)
    base_eff["defines"] = defines
    base_reach = reachable_knobs(base_eff, bodies)
    for k, v in parse_kv_pairs(args.set):
        kb = resolve_knob(k, knob_map)
        if not kb["ov"]:
            raise SystemExit(f"Error: '{kb['name']}' is a global #define flag; use 'maliang.py config --set {kb['short']}={v}' instead.")
        if kb["name"] not in base_reach:
            if kb["name"].startswith(TRACK_B_PREFIXES):
                raise SystemExit(f"Error: '{kb['name']}' is a Track B global knob (not read by Track A effects); use 'maliang.py config --set {kb['short']}={v}'.")
            avail = ", ".join(sorted(n[7:] for n in base_reach if n in knob_map and knob_map[n]["ov"]))
            raise SystemExit(f"Error: '{base_key}' does not read {kb['name']}. Supported knobs: {avail or '(none)'}")
        set_define(kb["ov"], format_hlsl_val(v, kb["type"], kb["default"]))

    base_eff["defines"] = defines
    blocks = [render_effect_block(args.name, base_eff, defines)]
    shadow_key = base_key + "Shadow"
    want_shadow = args.with_shadow if args.with_shadow is not None else (shadow_key in effects)
    eff_objs = [base_eff]
    if want_shadow:
        sh_eff = companion_shadow(base_eff, bodies, effects.get(shadow_key))
        eff_objs.append(sh_eff)
        blocks.append(render_effect_block(args.name + "Shadow", sh_eff, sh_eff["defines"]))

    includes = minimal_includes_for_effects(fx_dir, eff_objs)
    inc_str = "\n".join(f'\t"{inc}"' for inc in includes)
    shader_src = f"Includes = {{\n{inc_str}\n}}\n\n" + "\n\n".join(blocks) + "\n"

    if args.output:
        out_p = Path(args.output)
        out_p.parent.mkdir(parents=True, exist_ok=True)
        out_p.write_text(shader_src, encoding="utf-8", newline="\n")
        print(f"Wrote {out_p} (base={base_key}, defines={len(defines)}, shadow={'yes' if len(blocks) > 1 else 'no'})")
    else:
        sys.stdout.write(shader_src)
    return 0


def cmd_config(args: argparse.Namespace) -> int:
    fx_dir = resolve_fx_dir(args.fx_dir, modular=True)
    cfg_path = fx_dir / "maliang" / "maliang_user_config.fxh"
    knobs = parse_knobs(cfg_path)
    knob_map = {k["name"]: k for k in knobs}

    if args.show:
        grp = (args.group or "").upper()
        shown = [k for k in knobs if not grp or k["short"].startswith(grp)]
        print(f"Current values in {cfg_path} ({len(shown)}/{len(knobs)}):")
        for k in shown:
            print(f"  {k['short']:28s} = {k['default']}")
        return 0

    updates = {}
    for k, v in parse_kv_pairs(args.set):
        kb = resolve_knob(k, knob_map)
        updates[kb["name"]] = (kb["kind"], format_hlsl_val(v, kb["type"], kb["default"]))
    if not updates:
        raise SystemExit("Nothing to do. Pass --set KEY=VAL or --show [--group PREFIX].")

    out_override = Path(args.output) if args.output else None
    written = apply_knob_updates(updates, knob_map, out_override)
    print(f"Updated {', '.join(str(p) for p in written)} ({len(updates)} knob(s) changed)")
    return 0


def cmd_install(args: argparse.Namespace) -> int:
    root = repo_root()
    src_fx = resolve_fx_dir(args.fx_dir)
    engine = args.engine.lower()
    plat_src = (src_fx / "maliang" / "maliang_platform.fxh") if engine == "ck3" else (
        root / "docs" / f"maliang_platform_{engine}.fxh"
    )
    if not plat_src.exists():
        raise SystemExit(f"Error: platform template missing: {plat_src}")

    dst_mod = Path(args.mod).resolve()
    dst_fx = (dst_mod / "loading_screen" / "gfx" / "FX") if engine == "eu5" else (dst_mod / "gfx" / "FX")
    dst_ml = dst_fx / "maliang"

    plan: list[tuple[Path, Path]] = [
        (src_fx / fname, dst_fx / fname)
        for fname in ("maliang_noise_lut.dds", "maliang_optics_lut.dds")
    ]
    mod_arg = args.modules.strip().lower()
    mod_dir = root / "presets" / "modules"
    entries = {dst_fx / "maliang.shader": src_fx / "maliang.shader"}
    entries.update((dst_fx / name, mod_dir / name) for name in MOD_MODULES.values())
    if dst_fx.resolve() in (src_fx.resolve(), mod_dir.resolve(), (root / "gfx/FX").resolve()):
        raise SystemExit("Error: refusing to install over the source FX directory.")
    if mod_arg == "all":
        plan.insert(0, (src_fx / "maliang.shader", dst_fx / "maliang.shader"))
    else:
        wanted_mods = list(dict.fromkeys(x.strip() for x in mod_arg.split(",") if x.strip()))
        if not wanted_mods:
            raise SystemExit("Error: --modules requires at least one module or all.")
        for wm in wanted_mods:
            if wm not in MOD_MODULES:
                raise SystemExit(f"Error: unknown module '{wm}'. Valid: all, {', '.join(MOD_MODULES)}")
            mp = mod_dir / MOD_MODULES[wm]
            plan.append((mp, dst_fx / mp.name))
    if args.with_map:
        map_src = (src_fx / "maliang_map.shader") if engine == "ck3" else (root / "docs" / f"maliang_map_{engine}.shader")
        if not map_src.exists():
            raise SystemExit(f"Error: map shader template missing: {map_src}")
        map_dst = (dst_mod / "main_menu" / "gfx" / "FX" / "maliang_map.shader") if engine == "eu5" else (dst_fx / "maliang_map.shader")
        plan.append((map_src, map_dst))
        if engine == "eu5" and (root / "docs" / "maliang_eu5_mesh2.shader").exists():
            plan.append((root / "docs" / "maliang_eu5_mesh2.shader", dst_fx / "maliang_eu5_mesh2.shader"))

    for fxh in sorted((src_fx / "maliang").glob("*.fxh")):
        plan.append((plat_src if fxh.name == "maliang_platform.fxh" else fxh, dst_ml / fxh.name))

    if args.effects:
        eff_dir = root / "presets"
        wanted = [x.strip() for x in args.effects.split(",") if x.strip()]
        eff_files = sorted(eff_dir.glob("*.shader")) if wanted == ["all"] else [
            eff_dir / (w if w.endswith(".shader") else f"{w}.shader") for w in wanted
        ]
        for ep in eff_files:
            if ep.parent != eff_dir or not ep.is_file():
                raise SystemExit(f"Error: effect preset not found: {ep}")
            plan.append((ep, dst_fx / ep.name))

    return installer.install_core(dst_mod, plan, entries, engine, args.dry_run)


def cmd_patches(args: argparse.Namespace) -> int:
    root = repo_root()
    engine = args.engine.lower()
    avail = patcher.ENGINE_PATCHES[engine]
    if args.action in ("install", "remove") and not args.mod:
        raise SystemExit(f"Error: --mod is required for 'patches {args.action}' (to keep repo Track A clean).")

    dst_mod = Path(args.mod).resolve() if args.mod else root

    if args.adopt_existing and args.action != "install":
        raise SystemExit("Error: --adopt-existing is only valid with patches install.")
    selected = patcher.parse_modules(engine, args.modules)
    if not selected:
        raise SystemExit("Error: --modules requires at least one module or all.")
    built = {}
    if args.action == "install":
        game_dir = patcher.find_game_dir(engine, args.game_dir)
        built = {rel: content.encode("utf-8") for _, rel, content in patcher.build_patches(engine, selected, game_dir)}
    return installer.manage_patches(dst_mod, engine, avail, selected, args.action, built, args.dry_run, args.adopt_existing)


def cmd_grade(args: argparse.Namespace) -> int:
    if args.list_presets or not args.preset:
        print(f"3D Color Grading Presets ({len(GRADE_PRESETS)}, requires Track B module B5, zero 2D UI impact):")
        for name, (desc, vals) in GRADE_PRESETS.items():
            print(f"  {name:16s} {desc}")
        return 0
    key = args.preset.strip().lower()
    if key not in GRADE_PRESETS:
        raise SystemExit(f"Error: unknown grading preset '{args.preset}'. Valid: {', '.join(GRADE_PRESETS)}")
    fx_dir = resolve_fx_dir(args.fx_dir, modular=True)
    cfg_path = fx_dir / "maliang" / "maliang_user_config.fxh"
    knobs = parse_knobs(cfg_path)
    knob_map = {k["name"]: k for k in knobs}
    desc, vals = GRADE_PRESETS[key]
    updates: dict[str, tuple[str, str]] = {}
    for k, v in vals.items():
        kb = resolve_knob(k, knob_map)
        updates[kb["name"]] = (kb["kind"], format_hlsl_val(v, kb["type"], kb["default"]))
    if args.strength is not None:
        kb = resolve_knob("GRADE_STRENGTH", knob_map)
        updates[kb["name"]] = (kb["kind"], format_hlsl_val(str(args.strength), kb["type"], kb["default"]))
    if args.dry_run:
        print(f"[DRY-RUN] Would apply 3D color grade preset '{key}' ({desc}) to {cfg_path}:")
        for k, (_, v) in updates.items():
            print(f"  {k:28s} = {v}")
        return 0
    written = apply_knob_updates(updates, knob_map)
    print(f"Applied 3D color grade preset '{key}' ({desc}) -> {', '.join(str(p) for p in written)}")
    print("Run 'reloadfx all' in game console (ensure Track B module B5 is installed).")
    return 0


def _check_shader_static_ub(path: Path, txt: str, errors: list[str]) -> None:
    if "//" in txt or "/*" in txt:
        errors.append(f"[COMMENT] {path}: contains // or /* comment")
    for i, line in enumerate(txt.splitlines(), 1):
        s = line.lstrip()
        if s.startswith("#") and not patcher.DIRECTIVE_RE.match(s):
            errors.append(f"[HASH_COMMENT] {path}:{i}: {s[:60]}")
        for sm in re.finditer(r"\bsmoothstep\s*\(\s*(-?\d+(?:\.\d+)?f?)\s*,\s*(-?\d+(?:\.\d+)?f?)\s*,", line):
            try:
                e0 = float(sm.group(1).rstrip("fF"))
                e1 = float(sm.group(2).rstrip("fF"))
                if e0 > e1:
                    errors.append(f"[SPIRV_UB] {path}:{i}: reversed smoothstep({sm.group(1)}, {sm.group(2)}, ...)")
            except ValueError:
                pass
    if re.search(r"\bpow\s*\(\s*-", txt):
        errors.append(f"[SPIRV_UB] {path}: negative literal base in pow()")
    if path.name not in ("maliang_math.fxh", "maliang_vanilla_core.fxh", "maliang_atom_field.fxh"):
        for i, line in enumerate(txt.splitlines(), 1):
            if re.search(r"\bpow\s*\(", line):
                errors.append(f"[SPIRV_POW] {path}:{i}: raw pow() — use MaliangSafePow() to avoid zero-base NaN in SPIR-V/Metal")


def cmd_audit(args: argparse.Namespace) -> int:
    root = repo_root()
    fx_dir = resolve_fx_dir(args.fx_dir)
    ml_dir = fx_dir / "maliang"
    errors: list[str] = []

    shader_files = [fx_dir / "maliang.shader"] + ([fx_dir / "maliang_map.shader"] if (fx_dir / "maliang_map.shader").exists() else [])
    fxh_files = sorted(ml_dir.glob("*.fxh"))
    tpl_files = (
        sorted((root / "docs").glob("maliang_platform_*.fxh"))
        + sorted((root / "docs").glob("maliang_map_*.shader"))
        + sorted((root / "docs").glob("maliang_eu5_mesh2.shader"))
    ) if (root / "docs").exists() else []
    pdir = Path(args.presets_dir) if args.presets_dir else (root / "presets")
    preset_files = sorted(pdir.glob("*.shader")) if pdir.exists() else []
    module_files = sorted((pdir / "modules").glob("*.shader")) if (pdir / "modules").exists() else []

    # 1. Zero-comment + SPIR-V/GLSL static UB audit
    all_files = shader_files + fxh_files + tpl_files + preset_files + module_files
    for p in all_files:
        txt = p.read_text(encoding="utf-8")
        _check_shader_static_ub(p, txt, errors)

    # 2. Knob liveness across Track A + Track B patcher (word-boundary scan)
    knobs = parse_knobs(ml_dir / "maliang_user_config.fxh")
    knob_names = {k["name"] for k in knobs}
    ov_names = {k["ov"] for k in knobs if k["ov"]}
    cfg_names = {"maliang_user_config.fxh", "maliang_cfg_pbr.fxh", "maliang_cfg_vfx.fxh", "maliang_cfg_trackb.fxh"}
    corpus = "\n".join(p.read_text(encoding="utf-8") for p in fxh_files + shader_files if p.name not in cfg_names)
    patcher_py = Path(__file__).resolve().parent / "maliang_patcher.py"
    if patcher_py.exists():
        corpus += "\n" + patcher_py.read_text(encoding="utf-8")

    unused = sorted(n for n in knob_names if not re.search(rf"\b{re.escape(n)}\b", corpus))
    if unused:
        errors.append(f"[UNUSED_KNOBS] {len(unused)} unused: {unused}")

    # 3. Validate Effects, duplicate Effect names, preset/module Includes, entrypoints, states, and live ML_OV_* reachability
    valid_vs, valid_ps, valid_states, bodies = collect_shader_symbols(fxh_files)
    total_effects = 0
    seen_mod_en: set[str] = set()
    for sp in [fx_dir / "maliang.shader"] + preset_files + module_files:
        sp_txt = sp.read_text(encoding="utf-8")
        raw_names = re.findall(r"\bEffect\s+(\w+)\s*\{", sp_txt)
        seen_en: set[str] = set()
        for rn in raw_names:
            if rn in seen_en:
                errors.append(f"[DUP_EFFECT] {sp.name}: duplicate Effect '{rn}'")
            seen_en.add(rn)
            if sp in module_files:
                if rn in seen_mod_en:
                    errors.append(f"[MOD_COLLISION] {sp.name}: Effect '{rn}' duplicated across modular shaders")
                seen_mod_en.add(rn)
        p_incs = parse_shader_includes(sp)
        for inc in p_incs:
            if inc.startswith("maliang/") and not (fx_dir / inc).exists():
                errors.append(f"[BAD_INCLUDE] {sp.name}: missing include '{inc}'")
        inc_fxhs = [fx_dir / inc for inc in p_incs if inc.startswith("maliang/") and (fx_dir / inc).exists()]
        sp_vs, sp_ps, sp_states, _ = collect_shader_symbols(inc_fxhs)
        effs = parse_effects(sp)
        if sp not in module_files:
            total_effects += len(effs)
        for en, e in effs.items():
            vs, ps = e.get("VertexShader"), e.get("PixelShader")
            if vs and vs not in valid_vs:
                errors.append(f"[BAD_VS] {sp.name}::{en}: unknown VertexShader '{vs}'")
            elif vs and vs not in sp_vs:
                errors.append(f"[MISSING_INC_VS] {sp.name}::{en}: '{vs}' not provided by file Includes")
            if ps and ps not in valid_ps:
                errors.append(f"[BAD_PS] {sp.name}::{en}: unknown PixelShader '{ps}'")
            elif ps and ps not in sp_ps:
                errors.append(f"[MISSING_INC_PS] {sp.name}::{en}: '{ps}' not provided by file Includes")
            for st_key in ("BlendState", "RasterizerState", "DepthStencilState"):
                sv = e.get(st_key)
                if sv and sv not in valid_states:
                    errors.append(f"[BAD_STATE] {sp.name}::{en}: unknown {st_key} '{sv}'")
                elif sv and sv not in sp_states:
                    errors.append(f"[MISSING_INC_STATE] {sp.name}::{en}: '{sv}' not provided by file Includes")
            reach = reachable_knobs(e, bodies)
            for d in e["defines"]:
                tok = d.split()[0]
                if tok.startswith("ML_OV_"):
                    if tok not in ov_names:
                        errors.append(f"[BAD_OV] {sp.name}::{en}: unknown local override '{tok}'")
                    elif ("ML_CFG_" + tok[6:]) not in reach:
                        errors.append(f"[DEAD_OV] {sp.name}::{en}: '{tok}' is not read by {vs}/{ps}")

    for map_sp in [p for p in (shader_files + tpl_files) if ("maliang_map" in p.name or "mesh2" in p.name)]:
        m_txt = map_sp.read_text(encoding="utf-8")
        m_names = re.findall(r"\bEffect\s+(\w+)\s*\{", m_txt)
        total_effects += len(m_names)
        seen_mn: set[str] = set()
        for mn in m_names:
            if mn in seen_mn:
                errors.append(f"[DUP_EFFECT] {map_sp.name}: duplicate Effect '{mn}'")
            seen_mn.add(mn)

    print(f"Audited {len(all_files)} shader/fxh/template/preset files | {len(knobs)} live knobs | {total_effects} Effects")
    if errors:
        for err in errors:
            print("  FAIL:", err)
        return 1
    print("AUDIT PASS: 0 errors, 0 comments, 100% knob, Effect & ML_OV_* reachability integrity.")
    return 0


# ---------------- Shader Micro-Benchmark (`bench`) & Mod Validator (`check-mod`) ----------------

DEFAULT_BENCH_EFFECTS = [
    "maliang_silk",
    "maliang_jade",
    "maliang_bronze_lacquer",
    "maliang_court_pbr",
    "maliang_relief_pom",
    "maliang_court_hex_pbr",
    "maliang_court_masonry_aa",
    "maliang_silk_dqs",
    "maliang_wet_bronze",
    "maliang_wet_silk",
    "maliang_ink_outline",
    "maliang_neural_brocade",
    "maliang_vfx_saber_blade",
    "maliang_vfx_mir_surface",
    "maliang_vfx_shine_rays",
    "maliang_vfx_ray_banner",
    "maliang_vfx_scroll_unroll",
    "maliang_vfx_shatter",
]


def _find_hlsl_compiler(engine: str) -> tuple[str, Path]:
    key = engine.lower()
    tool = "dxc" if key in ("eu5", "dxc") else "fxc"
    found = shutil.which(tool)
    if found:
        return tool, Path(found)
    kits = Path(r"C:\Program Files (x86)\Windows Kits\10\bin")
    if kits.exists():
        cands = sorted(kits.glob(f"*/x64/{tool}.exe"), reverse=True)
        if cands:
            return tool, cands[0]
    raise SystemExit(f"Error: {tool}.exe not found in PATH or Windows Kits 10.")


def _bench_search_roots(engine: str, fx_dir: Path, game_dir: Path) -> list[Path]:
    if (game_dir / "cw").exists():
        return [fx_dir, game_dir]
    if engine == "eu5":
        return [
            fx_dir,
            game_dir / "game" / "loading_screen" / "gfx" / "FX",
            game_dir / "game" / "main_menu" / "gfx" / "FX",
            game_dir / "jomini" / "loading_screen" / "gfx" / "FX",
            game_dir / "jomini" / "main_menu" / "gfx" / "FX",
            game_dir / "clausewitz" / "loading_screen" / "gfx" / "FX",
            game_dir / "clausewitz" / "main_menu" / "gfx" / "FX",
        ]
    return [
        fx_dir,
        game_dir / "game" / "gfx" / "FX",
        game_dir / "jomini" / "gfx" / "FX",
        game_dir / "clausewitz" / "gfx" / "FX",
    ]


def _add_hlsl_semicolons(body: str) -> str:
    out = []
    for line in body.splitlines():
        s = line.strip()
        if s and not s.startswith("#") and not s.endswith((";", "{", "}", ",")):
            line = line.rstrip() + ";"
        out.append(line)
    return "\n".join(out)


def _parse_pdxfx_stage(txt: str, stage: str) -> tuple[list[str], list[tuple[str, object]], dict[str, tuple[str, str, str]]]:
    includes: list[str] = []
    items: list[tuple[str, object]] = []
    maincodes: dict[str, tuple[str, str, str]] = {}
    cb_idx = 0

    def walk(s: str, cur_stage: str | None) -> None:
        nonlocal cb_idx
        i, n = 0, len(s)
        while i < n:
            m = re.search(
                r"\b(Includes|VertexShader|PixelShader|GeometryShader|ComputeShader|HullShader|DomainShader|"
                r"VertexStruct|struct|ConstantBuffer|TextureSampler|Texture|Sampler|BufferTexture|BindlessResources|"
                r"Code|MainCode|Effect|BlendState|RasterizerState|DepthStencilState)\b",
                s[i:],
            )
            if not m:
                break
            kw = m.group(1)
            pos = i + m.end()
            while pos < n and s[pos].isspace():
                pos += 1
            if kw == "Includes":
                bm = re.match(r"=\s*\{", s[pos:])
                if not bm:
                    i = pos
                    continue
                bs, be = patcher.extract_brace_span(s, pos + bm.end())
                includes.extend(re.findall(r'"([^"]+)"', s[bs:be]))
                i = be + 1
            elif kw in ("VertexShader", "PixelShader", "GeometryShader", "ComputeShader", "HullShader", "DomainShader"):
                bm = re.match(r"=\s*\{", s[pos:])
                if not bm:
                    i = pos
                    continue
                bs, be = patcher.extract_brace_span(s, pos + bm.end())
                if kw == stage or (stage == "VertexShader" and kw == "PixelShader"):
                    walk(s[bs:be], kw)
                i = be + 1
            elif kw in ("Effect", "BlendState", "RasterizerState", "DepthStencilState", "BindlessResources"):
                bm = re.search(r"\{", s[pos:])
                if not bm:
                    break
                _, be = patcher.extract_brace_span(s, pos + bm.end())
                i = be + 1
            elif kw in ("VertexStruct", "struct"):
                nm = re.match(r"(\w+)\s*\{", s[pos:])
                if not nm:
                    i = pos
                    continue
                bs, be = patcher.extract_brace_span(s, pos + nm.end())
                if cur_stage in (None, stage):
                    body = _add_hlsl_semicolons(re.sub(r":\s*COMMENT\s*;?", ";", s[bs:be]))
                    items.append(("struct", (nm.group(1), f"struct {nm.group(1)} {{\n{body}\n}};")))
                i = be + 1
                if i < n and s[i] == ";":
                    i += 1
            elif kw == "ConstantBuffer":
                nm = re.match(r"\(\s*(\w+)\s*\)\s*\{", s[pos:])
                if not nm:
                    i = pos
                    continue
                bs, be = patcher.extract_brace_span(s, pos + nm.end())
                if cur_stage in (None, stage):
                    items.append(("cbuf", f"cbuffer CB_{nm.group(1)}_{cb_idx} {{\n{_add_hlsl_semicolons(s[bs:be])}\n}};"))
                    cb_idx += 1
                i = be + 1
            elif kw == "TextureSampler":
                nm = re.match(r"(\w+)\s*\{", s[pos:])
                if not nm:
                    i = pos
                    continue
                bs, be = patcher.extract_brace_span(s, pos + nm.end())
                if cur_stage in (None, stage) or (stage == "VertexShader" and cur_stage == "PixelShader"):
                    body = s[bs:be]
                    tm = re.search(r'(?i)\bType\s*=\s*"([^"]+)"', body)
                    sm = re.search(r'(?i)\bSamplerType\s*=\s*"([^"]+)"', body)
                    items.append(("samp", (nm.group(1), tm.group(1) if tm else "2D", sm.group(1) if sm else "Normal")))
                i = be + 1
            elif kw == "Texture":
                nm = re.match(r"(\w+)\s*\{", s[pos:])
                if not nm:
                    i = pos
                    continue
                bs, be = patcher.extract_brace_span(s, pos + nm.end())
                if cur_stage in (None, stage):
                    body = s[bs:be]
                    tm = re.search(r'(?i)\btype\s*=\s*"([^"]+)"', body)
                    fm = re.search(r'(?i)\bformat\s*=\s*(\w+)', body)
                    items.append(("tex", (nm.group(1), (tm.group(1) if tm else "2d").lower(), fm.group(1) if fm else "float4")))
                i = be + 1
            elif kw == "Sampler":
                nm = re.match(r"(\w+)\s*\{", s[pos:])
                if not nm:
                    i = pos
                    continue
                bs, be = patcher.extract_brace_span(s, pos + nm.end())
                if cur_stage in (None, stage):
                    sm = re.search(r'(?i)\bSamplerType\s*=\s*"([^"]+)"', s[bs:be])
                    items.append(("sampler_state", (nm.group(1), sm.group(1) if sm else "Normal")))
                i = be + 1
            elif kw == "BufferTexture":
                nm = re.match(r"(\w+)\s*\{", s[pos:])
                if not nm:
                    i = pos
                    continue
                bs, be = patcher.extract_brace_span(s, pos + nm.end())
                if cur_stage in (None, stage):
                    tm = re.search(r'(?i)\btype\s*=\s*(\w+)', s[bs:be])
                    items.append(("buf", (nm.group(1), tm.group(1) if tm else "float4")))
                i = be + 1
            elif kw == "Code":
                bm = re.match(r"\[\[", s[pos:])
                if not bm:
                    i = pos
                    continue
                end = s.find("]]", pos + bm.end())
                if end == -1:
                    break
                if cur_stage is None:
                    items.append(("shared_code", s[pos + bm.end() : end]))
                elif cur_stage == stage:
                    items.append(("stage_code", s[pos + bm.end() : end]))
                i = end + 2
            elif kw == "MainCode":
                nm = re.match(r"(\w+)\s*\{", s[pos:])
                if not nm:
                    i = pos
                    continue
                bs, be = patcher.extract_brace_span(s, pos + nm.end())
                if cur_stage == stage:
                    body = s[bs:be]
                    im = re.search(r'Input\s*=\s*"([^"]+)"', body)
                    om = re.search(r'Output\s*=\s*"([^"]+)"', body)
                    cm = re.search(r"Code\s*\[\[(.*?)\]\]", body, re.S)
                    if cm:
                        maincodes[nm.group(1)] = (
                            im.group(1) if im else "",
                            om.group(1) if om else "PDX_COLOR",
                            cm.group(1),
                        )
                i = be + 1
            else:
                i = pos

    walk(txt, None)
    return includes, items, maincodes


def _flatten_pdxfx_stage(engine: str, fx_dir: Path, game_dir: Path, stage: str, shader_path: Path | None = None) -> tuple[str, dict[str, tuple[str, str, str]]]:
    root = repo_root()
    roots = _bench_search_roots(engine, fx_dir, game_dir)
    plat_override = None if engine == "ck3" else (root / "docs" / f"maliang_platform_{engine}.fxh")
    visited: set[Path] = set()
    struct_chunks: list[str] = []
    cbuf_chunks: list[str] = []
    res_chunks: list[str] = ["SamplerState _ml_shared_samp;", "SamplerComparisonState _ml_shared_cmp_samp;"]
    shared_code: list[str] = []
    stage_code: list[str] = []
    seen_structs: set[str] = set()
    seen_res: set[str] = set()
    cb_gid = 0
    all_mcs: dict[str, tuple[str, str, str]] = {}

    def resolve_inc(name: str) -> Path:
        if plat_override and name == "maliang/maliang_platform.fxh" and plat_override.exists():
            return plat_override
        for r in roots:
            cand = r / name
            if cand.exists():
                return cand
        raise FileNotFoundError(f"Include not found: {name}")

    def proc(txt: str) -> None:
        nonlocal cb_gid
        cleaned = re.sub(r"(?m)^(\s*)@(if|ifdef|ifndef|elif|else|endif)\b", r"\1#\2", patcher.strip_comments(txt))
        incs, items, mcs = _parse_pdxfx_stage(cleaned, stage)
        for inc in incs:
            p = resolve_inc(inc)
            if p not in visited:
                visited.add(p)
                proc(p.read_text(encoding="utf-8", errors="replace"))
        for kind, val in items:
            if kind == "struct":
                nm, decl = val
                if nm not in seen_structs:
                    seen_structs.add(nm)
                    struct_chunks.append(decl)
            elif kind == "cbuf":
                cbuf_chunks.append(re.sub(r"cbuffer\s+CB_\w+", f"cbuffer CB_G_{cb_gid}", val, count=1))
                cb_gid += 1
            elif kind == "samp":
                nm, tt, st = val
                if nm not in seen_res:
                    seen_res.add(nm)
                    ttl = tt.lower()
                    if engine == "eu5" or (game_dir / "cw").exists():
                        wrap = "PdxTextureSamplerCube" if ttl == "cube" else ("PdxTextureSampler3D" if ttl == "3d" else ("PdxTextureSampler2DArray" if ttl == "2darray" else ("PdxTextureSampler2DCmp" if st.lower() == "compare" else "PdxTextureSampler2D")))
                        res_chunks.append(f"{wrap} {nm};")
                    elif ttl == "cube":
                        res_chunks.append(f"TextureCube _ml_t_{nm}; static const PdxTextureSamplerCube {nm} = {{ _ml_t_{nm}, _ml_shared_samp }};")
                    elif ttl == "3d":
                        res_chunks.append(f"Texture3D _ml_t_{nm}; static const PdxTextureSampler3D {nm} = {{ _ml_t_{nm}, _ml_shared_samp }};")
                    elif ttl == "2darray":
                        res_chunks.append(f"Texture2DArray _ml_t_{nm}; static const PdxTextureSampler2DArray {nm} = {{ _ml_t_{nm}, _ml_shared_samp }};")
                    elif st.lower() == "compare":
                        res_chunks.append(f"Texture2D _ml_t_{nm}; static const PdxTextureSampler2DCmp {nm} = {{ _ml_t_{nm}, _ml_shared_cmp_samp }};")
                    else:
                        res_chunks.append(f"Texture2D _ml_t_{nm}; static const PdxTextureSampler2D {nm} = {{ _ml_t_{nm}, _ml_shared_samp }};")
            elif kind == "tex":
                nm, tt, fmt = val
                if nm not in seen_res:
                    seen_res.add(nm)
                    ht = "TextureCube" if tt == "cube" else ("Texture3D" if tt == "3d" else ("Texture2DArray" if tt == "2darray" else "Texture2D"))
                    res_chunks.append(f"{ht}<{fmt}> {nm};")
            elif kind == "sampler_state":
                nm, st = val
                if nm not in seen_res:
                    seen_res.add(nm)
                    res_chunks.append(f"{'SamplerComparisonState' if st.lower() == 'compare' else 'SamplerState'} {nm};")
            elif kind == "buf":
                nm, bt = val
                if nm not in seen_res:
                    seen_res.add(nm)
                    res_chunks.append(f"Buffer<{bt}> {nm};")
            elif kind == "shared_code":
                shared_code.append(val)
            elif kind == "stage_code":
                stage_code.append(val)
        all_mcs.update(mcs)

    target_shader = shader_path if shader_path is not None else (fx_dir / "maliang.shader")
    proc(target_shader.read_text(encoding="utf-8"))
    def_common = resolve_inc("cw/defines_common.fxh").read_text(encoding="utf-8", errors="replace")
    def_hlsl = resolve_inc("cw/defines_hlsl.fxh").read_text(encoding="utf-8", errors="replace")
    stage_macro = "VERTEX_SHADER" if stage == "VertexShader" else "PIXEL_SHADER"
    preamble = "\n".join([
        "#define PDX_DIRECTX_11",
        "#define PDX_HLSL",
        f"#define {stage_macro}",
        def_hlsl,
        def_common,
        "#ifndef PdxTex2DLod0\n#define PdxTex2DLod0(samp,uv) PdxTex2DLod((samp),(uv),0)\n#endif",
        "#ifndef PdxTexCubeLod0\n#define PdxTexCubeLod0(samp,uv) PdxTexCubeLod((samp),(uv),0)\n#endif",
        "#ifndef PdxTex2DCmpLod0\n#define PdxTex2DCmpLod0(samp,uv,v) (samp)._Texture.SampleCmpLevelZero((samp)._Sampler,(uv),(v))\n#endif",
        "#ifndef PDX_MipOffset\n#define PDX_MipOffset 0.0f\n#endif",
        "#ifndef PDX_NumMips\n#define PDX_NumMips 8.0f\n#endif",
        "#ifndef PDX_MAX_HEIGHTMAP_COMPRESS_LEVELS\n#define PDX_MAX_HEIGHTMAP_COMPRESS_LEVELS 8\n#endif",
        "#ifndef PDX_MAX_DETAIL_TEXTURES\n#define PDX_MAX_DETAIL_TEXTURES 64\n#endif",
        "#ifndef ML_TEST_NO_DEFAULT_MESH_DEFINES",
        "#ifndef PDX_MESH_UV1\n#define PDX_MESH_UV1\n#endif",
        "#ifndef PDX_MESH_UV2\n#define PDX_MESH_UV2\n#endif",
        "#ifndef PDX_MESH_SKINNED\n#define PDX_MESH_SKINNED 4\n#endif",
        "#ifndef PDX_MESH_TANGENTS\n#define PDX_MESH_TANGENTS\n#endif",
        "#endif",
        *(["Texture2D _ml_bindless_2d[] : register(t0, space9);", "#define GetBindlessTexture2DNonUniform(idx) _ml_bindless_2d[NonUniformResourceIndex(idx)]"] if engine == "eu5" else []),
        *struct_chunks,
        *cbuf_chunks,
        *res_chunks,
        *shared_code,
        *stage_code,
    ])
    return preamble, all_mcs


def cmd_bench(args: argparse.Namespace) -> int:
    fx_dir = resolve_fx_dir(args.fx_dir)
    engine = args.engine.lower()
    tool, compiler = _find_hlsl_compiler(engine)
    game_dir = patcher.find_game_dir(engine, args.game_dir)
    effects = parse_effects(fx_dir / "maliang.shader")
    stage = "VertexShader" if args.stage == "vs" else "PixelShader"
    preamble, all_mcs = _flatten_pdxfx_stage(engine, fx_dir, game_dir, stage)

    if args.effects:
        targets = [ALIASES.get(x.strip().lower(), x.strip()) for x in args.effects.split(",") if x.strip()]
    else:
        targets = [e for e in DEFAULT_BENCH_EFFECTS if e in effects]

    print(f"MaLiang v1.0 GPU Shader Micro-Benchmark [{engine.upper()} | {tool.upper()} | {stage}]")
    print(f"{'Effect':32s} | {'Entry':24s} | {'Status':6s} | {'Slots':6s} | {'Tex':4s} | {'ALU':5s} | {'Temps':5s} | {'Warn':4s}")
    print("-" * 106)
    fails = 0
    with tempfile.TemporaryDirectory() as td:
        td_p = Path(td)
        for name in targets:
            if name not in effects:
                print(f"{name:32s} | {'(unknown)':24s} | {'MISS':6s} | {'-':6s} | {'-':4s} | {'-':5s} | {'-':5s} | {'-':4s}")
                fails += 1
                continue
            eff = effects[name]
            mc = eff.get(stage)
            if not mc or mc not in all_mcs:
                print(f"{name:32s} | {str(mc or '-'):24s} | {'SKIP':6s} | {'-':6s} | {'-':4s} | {'-':5s} | {'-':5s} | {'-':4s}")
                continue
            in_st, out_st, body = all_mcs[mc]
            if stage == "VertexShader":
                sig = f"{out_st} main( {in_st} Input )"
                prof = "vs_6_0" if tool == "dxc" else "vs_5_0"
            else:
                if out_st == "PDX_COLOR":
                    sig = f"float4 main( {in_st} Input, bool PDX_IsFrontFace : SV_IsFrontFace ) : SV_Target"
                else:
                    sig = f"{out_st} main( {in_st} Input, bool PDX_IsFrontFace : SV_IsFrontFace )"
                prof = "ps_6_0" if tool == "dxc" else "ps_5_0"
            defs_hdr = "\n".join(f"#define {d}" for d in eff["defines"])
            src = f"{defs_hdr}\n{preamble}\n{body.replace('PDX_MAIN', sig)}\n"
            hlsl_f = td_p / f"{name}.hlsl"
            asm_f = td_p / f"{name}.asm"
            hlsl_f.write_text(src, encoding="utf-8")
            cmd = (
                [str(compiler), "-T", prof, "-E", "main", "-Fc", str(asm_f), str(hlsl_f)]
                if tool == "dxc"
                else [str(compiler), "/nologo", "/O3", "/T", prof, "/E", "main", "/Fc", str(asm_f), str(hlsl_f)]
            )
            r = subprocess.run(cmd, capture_output=True, text=True)
            warn_cnt = sum(1 for l in (r.stderr + "\n" + r.stdout).splitlines() if "warning" in l.lower())
            if r.returncode != 0:
                fails += 1
                err_l = next((l.strip() for l in (r.stderr + "\n" + r.stdout).splitlines() if "error" in l.lower()), "compile error")
                em = re.search(r"error\b.*", err_l, re.I)
                short_err = em.group(0) if em else err_l
                print(f"{name:32s} | {mc:24s} | {'FAIL':6s} | {'-':6s} | {'-':4s} | {'-':5s} | {'-':5s} | {warn_cnt:4d}  {short_err[:72]}")
                continue
            asm = asm_f.read_text(encoding="utf-8", errors="replace") if asm_f.exists() else ""
            if tool == "fxc":
                sm = re.search(r"Approximately\s+(\d+)\s+instruction slots used(?:\s*\((\d+)\s+texture,\s*(\d+)\s+arithmetic\))?", asm)
                slots_n = int(sm.group(1)) if sm else 0
                if sm and sm.group(2):
                    tex_n = int(sm.group(2))
                    alu_n = int(sm.group(3))
                else:
                    tex_n = len(re.findall(r"^\s*(?:sample\w*|ld\w*|gather\w*)\b", asm, re.M))
                    alu_n = max(slots_n - tex_n, 0)
                slots, tex_s, alu_s = (str(slots_n) if sm else "-"), str(tex_n), str(alu_n)
                tm = re.search(r"dcl_temps\s+(\d+)", asm)
                temps = tm.group(1) if tm else "0"
            else:
                dx_ops = len(re.findall(r"^\s*(?:%\d+\s*=|call\s+void\s+@dx\.op)", asm, re.M))
                tex_n = len(re.findall(r"@dx\.op\.sample", asm))
                slots, tex_s, alu_s, temps = str(dx_ops), str(tex_n), str(max(dx_ops - tex_n, 0)), "DXIL"
            print(f"{name:32s} | {mc:24s} | {'PASS':6s} | {slots:6s} | {tex_s:4s} | {alu_s:5s} | {temps:5s} | {warn_cnt:4d}")
    return 1 if fails else 0


def _collect_mesh_submeshes(nodes: list) -> list[dict]:
    found: list[dict] = []

    def walk(items: list) -> None:
        for it in items:
            if it[0] != "obj":
                continue
            name, children = it[1], it[2]
            if name == "mesh":
                info: dict = {"has_u0": False, "has_u1": False, "has_ta": False, "shader": ""}
                for ch in children:
                    if ch[0] == "prop":
                        if ch[1] == "u0":
                            info["has_u0"] = True
                        elif ch[1] == "u1":
                            info["has_u1"] = True
                        elif ch[1] == "ta":
                            info["has_ta"] = True
                    elif ch[0] == "obj" and ch[1] == "material":
                        for mp_it in ch[2]:
                            if mp_it[0] == "prop" and mp_it[1] == "shader" and mp_it[3]:
                                raw = mp_it[3][0]
                                info["shader"] = raw.decode("utf-8", errors="replace").rstrip("\x00") if isinstance(raw, (bytes, bytearray)) else str(raw)
                found.append(info)
            else:
                walk(children)

    walk(nodes)
    return found


ASSET_TOKEN = re.compile(
    r'#[^\r\n]*|(?P<key>\bshader(?:_file)?\b)\s*=\s*"(?P<value>[^"]*)"|"[^"]*"|[{}]'
)


def asset_shader_blocks(txt: str):
    """Associate shader and shader_file only within their own meshsettings block."""
    stack = [[]]
    line, pos = 1, 0
    for match in ASSET_TOKEN.finditer(txt):
        line += txt.count("\n", pos, match.start())
        pos = match.start()
        if match[0] == "{":
            stack.append([])
        elif match[0] == "}" and len(stack) > 1:
            block = stack.pop()
            if block:
                yield block
        elif match["key"]:
            stack[-1].append((match["key"], match["value"], line))
    yield from (block for block in reversed(stack) if block)


def mod_fx_roots(root: Path, engine: str) -> list[Path]:
    if engine == "eu5":
        return [root / name / "gfx/FX" for name in ("loading_screen", "main_menu", "in_game")]
    return [root / "gfx/FX"]


def installed_fx_files(args: argparse.Namespace, mod_dir: Path) -> dict[str, Path]:
    # Overlay the specified roots in load order. A local replacement hides the
    # entire earlier file, including any Effects omitted from the replacement.
    roots = []
    for value in [*args.dependency, *([args.fx_dir] if args.fx_dir else [])]:
        dependency = Path(value).resolve()
        candidates = mod_fx_roots(dependency, args.engine)
        if not any(path.is_dir() for path in candidates):
            if dependency.is_dir() and any(dependency.glob("*.shader")):
                candidates = [dependency]
            else:
                raise SystemExit(f"Error: no shader directory in dependency {dependency}")
        roots.extend(candidates)
    roots.extend(mod_fx_roots(mod_dir, args.engine))
    files = {}
    for root in roots:
        if root.is_dir():
            for path in sorted(root.rglob("*")):
                if path.is_file() and path.suffix.lower() in (".shader", ".fxh", ".dds"):
                    files[path.relative_to(root).as_posix().lower()] = path
    return files


def cmd_check_mod(args: argparse.Namespace) -> int:
    mod_dir = Path(args.mod).resolve()
    if not mod_dir.is_dir():
        raise SystemExit(f"Error: mod directory not found: {mod_dir}")
    engine = args.engine.lower()
    files = installed_fx_files(args, mod_dir)
    issues: list[str] = []
    warnings: list[str] = []
    valid_effects: dict[str, dict] = {}
    by_file: dict[str, dict] = {}
    ml_files = set()
    for rel, path in files.items():
        if not rel.endswith((".shader", ".fxh")):
            continue
        text = patcher.strip_comments(path.read_text(encoding="utf-8", errors="replace"))
        if rel.endswith(".shader"):
            by_file[rel] = parse_effects(path, text=text)
            valid_effects.update(by_file[rel])
        for block in re.findall(r"\bIncludes\s*=\s*\{([^}]*)\}", text, re.S):
            for inc in re.findall(r'"(maliang/[^"]+)"', block):
                ml_files.add(rel)
                if inc.lower() not in files:
                    issues.append(f"[MISSING_INCLUDE] {rel} requires {inc}")

    has_mono = "maliang.shader" in files
    has_mods = any(name in files for name in MOD_MODULES.values())
    if has_mono and has_mods:
        issues.append("[MOD_COLLISION] Both monolithic maliang.shader and modular entry points are loaded.")
    lut_present = sum(name in files for name in ("maliang_noise_lut.dds", "maliang_optics_lut.dds"))
    has_any_shader = has_mono or has_mods
    if not has_any_shader and lut_present == 0:
        warnings.append(f"No Track A core in {mod_dir.name}. Specify --dependency MOD_ROOT if loaded separately.")
    elif not (has_any_shader and lut_present == 2):
        issues.append(f"Incomplete Track A core: shader={'yes' if has_any_shader else 'no'}, LUTs={lut_present}/2.")

    model_roots = (
        [mod_dir / "in_game" / "gfx" / "models", mod_dir / "main_menu" / "gfx" / "models", mod_dir / "loading_screen" / "gfx" / "models", mod_dir / "gfx" / "models"]
        if engine == "eu5"
        else [mod_dir / "gfx" / "models"]
    )
    asset_files: list[Path] = []
    mesh_files: list[Path] = []
    for mr in model_roots:
        if mr.exists():
            asset_files.extend(sorted(mr.rglob("*.asset")))
            mesh_files.extend(sorted(mr.rglob("*.mesh")))

    asset_refs = 0
    for af in asset_files:
        txt = af.read_text(encoding="utf-8", errors="replace")
        for block in asset_shader_blocks(txt):
            paths = [(v, n) for k, v, n in block if k == "shader_file"]
            shaders = [(v, n) for k, v, n in block if k == "shader"]
            relative_paths = [raw.replace("\\", "/").lower().removeprefix("gfx/fx/") for raw, _ in paths]
            ml_path = any("maliang" in rel or "fx_" in rel or rel in ml_files for rel in relative_paths)
            if not ml_path and not any(v.startswith(("maliang_", "fx_")) for v, _ in shaders):
                continue
            location = af.relative_to(mod_dir)
            if len(paths) > 1:
                issues.append(f"[ASSET_AMBIGUOUS_SHADER_FILE] {location}:{paths[1][1]}: multiple shader_file values")
                continue
            available = valid_effects
            where = "in installed shaders"
            if paths:
                raw, ln = paths[0]
                rel = relative_paths[0]
                # Do not strip a subdirectory or silently fall back to a different file.
                if rel not in by_file:
                    issues.append(f"[ASSET_MISSING_SHADER_FILE] {location}:{ln}: shader_file '{raw}' not found")
                    continue
                available = by_file[rel]
                where = f"in '{raw}'"
            for shader, ln in shaders:
                asset_refs += 1
                if shader not in available:
                    sugg = difflib.get_close_matches(shader, list(available), n=3)
                    hint = f" (did you mean {', '.join(sugg)}?)" if sugg else ""
                    issues.append(f"[ASSET_BAD_SHADER] {location}:{ln}: unknown '{shader}' {where}{hint}")

    uv1_needed_vs = {
        "VS_maliang_billboard", "VS_maliang_orbit_quad", "VS_maliang_vortex",
        "VS_maliang_plexus_nodes", "VS_maliang_plexus_edges", "VS_maliang_plexus_facets",
        "VS_maliang_aux_burst", "VS_maliang_trail", "VS_maliang_form",
        "VS_maliang_blackhole_stream", "VS_maliang_getcolor",
        "VS_maliang_lightning", "VS_maliang_vortex_shell", "VS_maliang_flame_tongue",
        "VS_maliang_tao_knot",
    }
    mesh_refs = 0
    for mf in mesh_files:
        try:
            raw = mf.read_bytes()
            if raw[:4] != b"@@b@":
                continue
            subs = _collect_mesh_submeshes(mesh_packer.parse_pdxmesh(raw))
        except Exception as exc:
            warnings.append(f"[MESH_PARSE_SKIP] {mf.relative_to(mod_dir)}: {exc}")
            continue
        for idx, sub in enumerate(subs):
            sh = sub["shader"]
            if not (sh.startswith("maliang_") or sh.startswith("fx_")):
                continue
            mesh_refs += 1
            if sh not in valid_effects:
                sugg = difflib.get_close_matches(sh, list(valid_effects), n=3)
                issues.append(f"[MESH_BAD_SHADER] {mf.relative_to(mod_dir)}#sub{idx}: unknown '{sh}'" + (f" (did you mean {', '.join(sugg)}?)" if sugg else ""))
                continue
            eff = valid_effects[sh]
            defs_set = {d.split()[0] for d in eff["defines"]}
            needs_uv1 = (eff.get("VertexShader") in uv1_needed_vs) or bool(defs_set & {"MALIANG_CLOTH_DYN", "MALIANG_VAT_DEFORM", "MALIANG_SHATTER_FX"})
            if needs_uv1 and not sub["has_u1"]:
                issues.append(f"[MESH_NO_UV1] {mf.relative_to(mod_dir)}#sub{idx} ({sh}): missing UV1 channel required by shader")
            if eff.get("PixelShader") == "PS_maliang_pbr" and not sub["has_ta"]:
                warnings.append(f"[MESH_NO_TANGENT] {mf.relative_to(mod_dir)}#sub{idx} ({sh}): missing TANGENT stream")

    print(f"Checked mod '{mod_dir.name}' [{engine.upper()}]: {len(asset_files)} .asset ({asset_refs} MaLiang refs), {len(mesh_files)} .mesh ({mesh_refs} MaLiang submeshes)")
    for w in warnings[:20]:
        print("  WARN:", w)
    if len(warnings) > 20:
        print(f"  ... ({len(warnings) - 20} more warnings)")
    if issues:
        for err in issues:
            print("  FAIL:", err)
        return 1
    print(f"CHECK-MOD PASS: 0 errors ({len(warnings)} warning(s)).")
    return 0


# ---------------- Declarative Atomic Recipe Composer (`compose`) ----------------

COMPOSE_DOMAINS: dict[str, dict] = {
    "lbs":             {"desc": "Exact cofactor LBS skinning + Frobenius volume preservation", "defs": [], "shadow_defs": []},
    "dqs":             {"desc": "Dual-Quaternion Skinning (zero candy-wrapper collapse)", "defs": ["MALIANG_DQS_SKIN"], "shadow_defs": ["MALIANG_DQS_SKIN"]},
    "cloth_dyn":       {"desc": "Analytic C1 cloth-wave TBN + shadow sync (needs UV1)", "defs": ["MALIANG_CLOTH_DYN", "MALIANG_UV1_EMBED"], "shadow_defs": ["MALIANG_CLOTH_DYN", "MALIANG_UV1_EMBED"]},
    "vat":             {"desc": "Offline physics Vertex Animation Texture playback (needs UV1 + VAT DDS)", "defs": ["MALIANG_VAT_DEFORM", "MALIANG_VAT_PBR", "MALIANG_UV1_EMBED"], "shadow_defs": ["MALIANG_VAT_DEFORM", "MALIANG_UV1_EMBED"], "no_cull": True},
    "scroll":          {"desc": "Inextensible 3D cylinder scroll unroll + shadow sync", "defs": ["MALIANG_SCROLL_UNROLL"], "shadow_defs": ["MALIANG_SCROLL_UNROLL"], "no_cull": True},
    "shatter":         {"desc": "Per-shard ballistic shatter explosion + shadow sync", "defs": ["MALIANG_SHATTER_FX", "MALIANG_UV1_EMBED"], "shadow_defs": ["MALIANG_SHATTER_FX", "MALIANG_UV1_EMBED"], "no_cull": True},
    "shatter_reverse": {"desc": "Reverse spring-overshoot shard reassembly + shadow sync", "defs": ["MALIANG_SHATTER_FX", "MALIANG_SHATTER_REVERSE", "MALIANG_UV1_EMBED"], "shadow_defs": ["MALIANG_SHATTER_FX", "MALIANG_SHATTER_REVERSE", "MALIANG_UV1_EMBED"], "no_cull": True},
    "barr_bend":       {"desc": "Jacobian-exact taper+twist+bend deformer + shadow sync", "defs": ["MALIANG_DEFORM_BARR"], "shadow_defs": ["MALIANG_DEFORM_BARR"], "no_cull": True},
    "page_curl":       {"desc": "Conical 3D isometric page curl + shadow sync", "defs": ["MALIANG_PAGE_CURL"], "shadow_defs": ["MALIANG_PAGE_CURL"], "no_cull": True},
    "pga_screw":       {"desc": "PGA screw-motor helical rigid orbit + shadow sync", "defs": ["MALIANG_PGA_SCREW"], "shadow_defs": ["MALIANG_PGA_SCREW"]},
    "pom":             {"desc": "5-step relief Parallax Occlusion Mapping + 2-step soft self-shadow", "defs": ["MALIANG_RELIEF_POM"], "shadow_defs": []},
    "hex_tile":        {"desc": "3-tap Hexagonal Stochastic De-Tiling (zero repetition seams)", "defs": ["MALIANG_HEX_TILE"], "shadow_defs": []},
    "flow_uv":         {"desc": "Dual-phase flow-map UV advection (seamless texture flow)", "defs": ["MALIANG_FLOW_UV"], "shadow_defs": []},
    "seam_aa":         {"desc": "Analytical box-filtered masonry/engraving seam AA", "defs": ["MALIANG_SEAM_AA"], "shadow_defs": []},
    "nearest_aa":      {"desc": "Analytical sub-texel nearest-UV AA for crisp heraldry & pixel emblems", "defs": ["MALIANG_NEAREST_AA"], "shadow_defs": []},
    "holo_glitch":     {"desc": "Holographic scanline + row-shear RGB prism glitch", "defs": ["MALIANG_HOLO_GLITCH"], "shadow_defs": [], "no_cull": True},
    "weingarten_aa":   {"desc": "Weingarten curvature tensor + directional SpecAA", "defs": ["MALIANG_WEINGARTEN_AA"], "shadow_defs": []},
}

COMPOSE_BASES: dict[str, dict] = {
    "silk":              {"desc": "EON diffuse + LTC sheen + SGGX microflake yarn + aniso GGX", "vs": "VS_maliang_standard", "ps": "PS_maliang_pbr", "defs": ["MALIANG_SILK", "MALIANG_SKIP_CURVATURE", "PDX_MESH_BLENDSHAPES"], "shadow": True},
    "jade":              {"desc": "Beer-Lambert translucent jade + Snell parallax + polish coat slab", "vs": "VS_maliang_standard", "ps": "PS_maliang_pbr", "defs": ["MALIANG_JADE", "PDX_MESH_BLENDSHAPES"], "shadow": True},
    "bronze":            {"desc": "Complex-IOR metal Fresnel + aniso GGX + Airy patina + lacquer slab", "vs": "VS_maliang_standard", "ps": "PS_maliang_pbr", "defs": ["MALIANG_BRONZE_LACQUER", "PDX_MESH_BLENDSHAPES"], "shadow": True},
    "scale":             {"desc": "Airy dielectric thin-film iridescence + keratin coat slab", "vs": "VS_maliang_standard", "ps": "PS_maliang_pbr", "defs": ["MALIANG_MYTHIC_SCALE", "PDX_MESH_BLENDSHAPES"], "shadow": True},
    "neural_brocade":    {"desc": "2-layer 8-neuron Tiny-MLP neural BTF brocade + coat slab", "vs": "VS_maliang_standard", "ps": "PS_maliang_pbr", "defs": ["MALIANG_NEURAL_BROCADE", "MALIANG_SILK", "MALIANG_SKIP_CURVATURE", "PDX_MESH_BLENDSHAPES"], "shadow": True},
    "court":             {"desc": "Multi-light Royal Court PBR + MRP area lights + HDR relight", "vs": "VS_maliang_standard", "ps": "PS_maliang_pbr", "defs": ["MALIANG_COURT_PBR"], "shadow": True},
    "skin":              {"desc": "Curvature skin SSS + pore specular", "vs": "VS_maliang_standard", "ps": "PS_maliang_pbr", "defs": ["MALIANG_SKIN", "MALIANG_SKIP_CURVATURE", "PDX_MESH_BLENDSHAPES"], "shadow": True},
    "eye":               {"desc": "Snell cornea dome refraction + iris caustics + limbal ring", "vs": "VS_maliang_standard", "ps": "PS_maliang_pbr", "defs": ["MALIANG_EYE", "MALIANG_SKIP_CURVATURE"], "shadow": False},
    "hair":              {"desc": "3-lobe R+TT+TRT cylindrical fiber BSDF + azimuthal LUT + mip A2C", "vs": "VS_maliang_standard", "ps": "PS_maliang_pbr", "defs": ["MALIANG_HAIR", "MALIANG_SKIP_CURVATURE", "PDX_MESH_BLENDSHAPES"], "blend": "maliang_alpha_to_coverage", "rs": "maliang_no_cull", "shadow": True},
    "fur":               {"desc": "3-lobe R+TT+TRT cylindrical fur BSDF + mip A2C", "vs": "VS_maliang_standard", "ps": "PS_maliang_pbr", "defs": ["MALIANG_FEATHER_FUR", "MALIANG_SKIP_CURVATURE", "PDX_MESH_BLENDSHAPES"], "blend": "maliang_alpha_to_coverage", "rs": "maliang_no_cull", "shadow": True},
    "velvet":            {"desc": "Deep-nap plush velvet + 4096-spp Charlie/LTC grazing sheen", "vs": "VS_maliang_standard", "ps": "PS_maliang_pbr", "defs": ["MALIANG_VELVET", "MALIANG_SKIP_CURVATURE", "PDX_MESH_BLENDSHAPES"], "shadow": True},
    "feather":           {"desc": "Iridescent plumage combining cylindrical fiber BSDF + diffraction grating", "vs": "VS_maliang_standard", "ps": "PS_maliang_pbr", "defs": ["MALIANG_FEATHER", "MALIANG_SKIP_CURVATURE", "PDX_MESH_BLENDSHAPES"], "blend": "maliang_alpha_to_coverage", "rs": "maliang_no_cull", "shadow": True},
    "teeth":             {"desc": "Translucent ivory enamel SSS + wet multi-light clearcoat + cavity AO", "vs": "VS_maliang_standard", "ps": "PS_maliang_pbr", "defs": ["MALIANG_TEETH", "MALIANG_SKIP_CURVATURE", "PDX_MESH_BLENDSHAPES"], "shadow": True},
    "porcelain_ge":      {"desc": "Song Ge-ware iron+gold Voronoi crackle + diffusion SSS + dual-lobe glaze", "vs": "VS_maliang_standard", "ps": "PS_maliang_pbr", "defs": ["MALIANG_PORCELAIN_CRACKLE", "MALIANG_BURLEY_SSS", "MALIANG_WEINGARTEN_AA", "PDX_MESH_BLENDSHAPES"], "shadow": True},
    "yohen_tenmoku":     {"desc": "Yohen Tenmoku crystal diffraction + analytic Airy oil-spot thin film", "vs": "VS_maliang_standard", "ps": "PS_maliang_pbr", "defs": ["MALIANG_BRONZE_LACQUER", "MALIANG_DIFFRACTION", "MALIANG_ANALYTIC_THINFILM", "PDX_MESH_BLENDSHAPES"], "shadow": True},
    "lantern_thin":      {"desc": "Thin-walled backlit translucency for silk lanterns & scroll paper", "vs": "VS_maliang_standard", "ps": "PS_maliang_pbr", "defs": ["MALIANG_THIN_WALLED", "MALIANG_SKIP_CURVATURE", "PDX_MESH_BLENDSHAPES"], "rs": "maliang_no_cull", "shadow": True},
    "saber":             {"desc": "Analytic SDF crimson-gold plasma blade (92 PS slots)", "vs": "VS_maliang_standard", "ps": "PS_maliang_saber_blade", "defs": [], "blend": "maliang_rt_additive", "rs": "maliang_no_cull", "ds": "maliang_depth_ro", "shadow": False},
    "saber_thunder":     {"desc": "Analytic SDF cyan-violet electric thunder blade", "vs": "VS_maliang_standard", "ps": "PS_maliang_saber_blade", "defs": ["MALIANG_SABER_THUNDER"], "blend": "maliang_rt_additive", "rs": "maliang_no_cull", "ds": "maliang_depth_ro", "shadow": False},
    "mir":               {"desc": "Faceted low-poly fractal terrain + contour glow", "vs": "VS_maliang_mir_surface", "ps": "PS_maliang_mir_surface", "defs": [], "blend": "maliang_rt_alpha", "rs": "maliang_no_cull", "ds": "maliang_depth_ro", "shadow": False},
    "shine":             {"desc": "6-step radial volumetric god-ray halo", "vs": "VS_maliang_standard", "ps": "PS_maliang_shine_rays", "defs": [], "blend": "maliang_rt_additive", "rs": "maliang_no_cull", "ds": "maliang_depth_ro", "shadow": False},
    "tao":               {"desc": "(3,5) torus-knot RMF extruded spirit PBR tube", "vs": "VS_maliang_tao_knot", "ps": "PS_maliang_vfx_3d", "defs": ["MALIANG_SPIRIT_PBR", "MALIANG_UV1_EMBED"], "blend": "maliang_rt_alpha", "rs": "maliang_no_cull", "ds": "maliang_depth_ro", "shadow": False},
    "ray_banner":        {"desc": "4-step Newton-Raphson 3D ray-traced waving banner on a single quad", "vs": "VS_maliang_standard", "ps": "PS_maliang_ray_banner", "defs": [], "blend": "maliang_rt_alpha", "rs": "maliang_no_cull", "ds": "maliang_depth_ro", "shadow": False},
    "liquid_vessel":     {"desc": "Single-pass sloshing liquid/wine vessel + meniscus + caustics", "vs": "VS_maliang_standard", "ps": "PS_maliang_liquid_vessel", "defs": [], "blend": "maliang_rt_alpha", "rs": "maliang_no_cull", "ds": "maliang_depth_ro", "shadow": False},
    "interior_room":     {"desc": "Single-pass parallax 3D room interior + triplanar RNM", "vs": "VS_maliang_standard", "ps": "PS_maliang_interior_room", "defs": [], "blend": "maliang_rt_opaque", "rs": "maliang_back_cull", "ds": "maliang_depth_rw", "shadow": True},
    "gem_fire":          {"desc": "Convex dodecahedron 2-bounce TIR gem ray-trace + Cauchy spectral fire", "vs": "VS_maliang_standard", "ps": "PS_maliang_gem_fire", "defs": [], "blend": "maliang_rt_alpha", "rs": "maliang_back_cull", "ds": "maliang_depth_ro", "shadow": False},
    "pocket_universe":   {"desc": "8-slice IGN blue-noise fractal pocket universe + curl nebula orb", "vs": "VS_maliang_standard", "ps": "PS_maliang_pocket_universe", "defs": [], "blend": "maliang_rt_alpha", "rs": "maliang_back_cull", "ds": "maliang_depth_ro", "shadow": False},
    "optical_flare":     {"desc": "Anamorphic lens streak + starburst + RGB chromatic ghosting flare", "vs": "VS_maliang_standard", "ps": "PS_maliang_optical_flare", "defs": [], "blend": "maliang_rt_additive", "rs": "maliang_no_cull", "ds": "maliang_depth_ro", "shadow": False},
    "droste_runes":      {"desc": "Conformal Droste spiral + exact quadratic Bezier runes + Dash SDF", "vs": "VS_maliang_standard", "ps": "PS_maliang_sacred_geometry", "defs": [], "blend": "maliang_rt_additive", "rs": "maliang_no_cull", "ds": "maliang_depth_ro", "shadow": False},
    "hopf_cage":         {"desc": "4D S^3 Hopf fibration linked Villarceau circle orbital aura", "vs": "VS_maliang_standard", "ps": "PS_maliang_sacred_geometry", "defs": ["MALIANG_GEO_HOPF"], "blend": "maliang_rt_additive", "rs": "maliang_no_cull", "ds": "maliang_depth_ro", "shadow": False},
    "hyperbolic_mirror": {"desc": "Poincare disk {7,3} non-Euclidean hyperbolic bronze mirror tessellation", "vs": "VS_maliang_standard", "ps": "PS_maliang_sacred_geometry", "defs": ["MALIANG_GEO_HYPERBOLIC"], "blend": "maliang_rt_alpha", "rs": "maliang_no_cull", "ds": "maliang_depth_ro", "shadow": False},
    "goursat_crystal":   {"desc": "Algebraic quartic Goursat crystal ray-trace + Beer-Lambert refraction", "vs": "VS_maliang_standard", "ps": "PS_maliang_sacred_geometry", "defs": ["MALIANG_GEO_GOURSAT"], "blend": "maliang_rt_alpha", "rs": "maliang_no_cull", "ds": "maliang_depth_ro", "shadow": False},
    "volumetric_cloud":  {"desc": "3D ray-marched volumetric cloud/fog proxy with curl turbulence & HG phase", "vs": "VS_maliang_vol_proxy", "ps": "PS_maliang_vol_cloud", "defs": [], "blend": "maliang_rt_premul", "rs": "maliang_front_cull", "ds": "maliang_depth_ro", "shadow": False},
}

COMPOSE_LAYERS: dict[str, dict] = {
    "wet_coat":         {"desc": "TIR coat darkening + water-film clearcoat slab", "defs": ["MALIANG_WET_SURFACE", "ML_OV_WETNESS 0.85f"]},
    "gauze":            {"desc": "IGN blue-noise zero-grid sheer silk transparency", "defs": ["MALIANG_IGN_GAUZE"], "no_cull": True},
    "ink_outline":      {"desc": "Curvature-adaptive dry-brush sumi-e ink outline", "defs": ["MALIANG_INK_OUTLINE"]},
    "guofeng_ink":      {"desc": "ShuiMo ink wash + FeiBai dry brush + ShiLu/ShiQing mineral slab", "defs": ["MALIANG_GUOFENG_INK"]},
    "cel_toon":         {"desc": "Crisp cel terminator + warm SSS shadow band + rim", "defs": ["MALIANG_CEL_TOON"]},
    "cel_hair":         {"desc": "Hair cel terminator + view-space angel-ring highlight", "defs": ["MALIANG_CEL_TOON", "MALIANG_CEL_HAIR"]},
    "halftone":         {"desc": "Print CMYK angled screen halftone dots", "defs": ["MALIANG_HALFTONE"]},
    "woodblock":        {"desc": "Woodblock engraving linear hatching + CMYK paper", "defs": ["MALIANG_HALFTONE", "MALIANG_WOODBLOCK"]},
    "porcelain_crackle":{"desc": "Ge-ware Voronoi iron+gold crackle relief + dual-lobe glaze", "defs": ["MALIANG_PORCELAIN_CRACKLE"]},
    "diffraction":      {"desc": "4-order Fraunhofer diffraction grating rainbow iridescence", "defs": ["MALIANG_DIFFRACTION"]},
    "analytic_thinfilm":{"desc": "Analytical Airy thin-film spectral RGB interference", "defs": ["MALIANG_ANALYTIC_THINFILM"]},
    "thin_walled":      {"desc": "Thin-walled backlit translucency (lanterns, scrolls, foliage)", "defs": ["MALIANG_THIN_WALLED"], "no_cull": True},
    "burley_sss":       {"desc": "Normalized diffusion SSS (wax, jade, porcelain)", "defs": ["MALIANG_BURLEY_SSS"]},
    "snow_accum":       {"desc": "Top-down height-lerp snow accumulation + normal flattening", "defs": ["MALIANG_TOPCOAT_ACCUM"]},
    "dust_accum":       {"desc": "Top-down terracotta tomb dust accumulation in crevices", "defs": ["MALIANG_TOPCOAT_ACCUM", "MALIANG_TOPCOAT_DUST"]},
    "moss_accum":       {"desc": "Top-down weathered stone/bronze moss accumulation", "defs": ["MALIANG_TOPCOAT_ACCUM", "MALIANG_TOPCOAT_MOSS"]},
    "gyroid_carve":     {"desc": "3D seamless TPMS Gyroid openwork carving (hollow jade/censer lattice)", "defs": ["MALIANG_GYROID_CARVE"], "no_cull": True},
    "hex_shield":       {"desc": "Analytical hex-lattice forcefield + impact shockwave ripple", "defs": ["MALIANG_HEX_SHIELD"], "no_cull": True},
    "sharpen_cas":      {"desc": "5-tap Contrast-Adaptive Sharpening on albedo", "defs": ["MALIANG_SHARPEN_CAS"]},
    "normal_r_emissive":{"desc": "Zero-texture NormalMap.r emissive channel + peak-normalized HDR glow", "defs": ["MALIANG_NORMAL_R_EMISSIVE"]},
    "body_ao_shadow":   {"desc": "Analytical sphere/capsule portrait body AO + soft self-shadow", "defs": ["MALIANG_BODY_AO_SHADOW"]},
    "dissolve_burn":    {"desc": "Animated blackbody burn-edge dissolve", "defs": ["MALIANG_BURN_DISSOLVE", "MALIANG_DISSOLVE_ANIM"], "no_cull": True},
    "dissolve_jade":    {"desc": "Animated celadon jade-edge dissolve", "defs": ["MALIANG_BURN_DISSOLVE", "MALIANG_DISSOLVE_ANIM", "MALIANG_DISSOLVE_JADE"], "no_cull": True},
    "morph_gold":       {"desc": "Boundary-eroded gilded gold statue morph", "defs": ["ML_OV_MORPH_MODE 1"]},
    "morph_jade":       {"desc": "Boundary-eroded imperial jade statue morph", "defs": ["ML_OV_MORPH_MODE 2"]},
    "morph_terracotta": {"desc": "Boundary-eroded terracotta clay statue morph", "defs": ["ML_OV_MORPH_MODE 3"]},
    "morph_frost":      {"desc": "Boundary-eroded frozen ice crystal morph", "defs": ["ML_OV_MORPH_MODE 4"]},
    "morph_ember":      {"desc": "Boundary-eroded charred volcanic ember morph", "defs": ["ML_OV_MORPH_MODE 5"]},
    "varied":           {"desc": "Paradox portrait pattern variation mask support", "defs": ["VARIATIONS_ENABLED"]},
    "coa":              {"desc": "Paradox Coat-of-Arms projection support", "defs": ["COA_ENABLED"]},
    "a2c":              {"desc": "Mip-sharpened Alpha-to-Coverage cutout", "defs": ["MALIANG_A2C_SHARPEN"], "blend": "maliang_alpha_to_coverage", "no_cull": True},
}


def cmd_compose(args: argparse.Namespace) -> int:
    if args.list_atoms or not args.name:
        print(f"MaLiang v1.0 Atomic Composable Primitives ({len(COMPOSE_DOMAINS)} domains x {len(COMPOSE_BASES)} bases x {len(COMPOSE_LAYERS)} layers):")
        print("\n[Domains --domain a,b]")
        for k, v in COMPOSE_DOMAINS.items():
            print(f"  {k:18s} {v['desc']}")
        print("\n[Bases --base a[,b]]")
        for k, v in COMPOSE_BASES.items():
            print(f"  {k:18s} {v['desc']}")
        print("\n[Layers --layer a,b]")
        for k, v in COMPOSE_LAYERS.items():
            print(f"  {k:18s} {v['desc']}")
        return 0

    if not re.match(r"^[A-Za-z_]\w*$", args.name):
        raise SystemExit(f"Error: invalid Effect identifier '{args.name}'")

    fx_dir = resolve_fx_dir(args.fx_dir, modular=True)
    knobs = parse_knobs(fx_dir / "maliang" / "maliang_user_config.fxh")
    knob_map = {k["name"]: k for k in knobs}
    _, _, _, bodies = collect_shader_symbols(sorted((fx_dir / "maliang").glob("*.fxh")))

    base_keys = [x.strip().lower() for x in (args.base or "silk").split(",") if x.strip()]
    dom_keys = [x.strip().lower() for x in (args.domain or "").split(",") if x.strip()]
    lay_keys = [x.strip().lower() for x in (args.layer or "").split(",") if x.strip()]

    for k in base_keys:
        if k not in COMPOSE_BASES:
            raise SystemExit(f"Error: unknown base atom '{k}'. Run 'maliang.py compose --list-atoms'.")
    for k in dom_keys:
        if k not in COMPOSE_DOMAINS:
            raise SystemExit(f"Error: unknown domain atom '{k}'. Run 'maliang.py compose --list-atoms'.")
    for k in lay_keys:
        if k not in COMPOSE_LAYERS:
            raise SystemExit(f"Error: unknown layer atom '{k}'. Run 'maliang.py compose --list-atoms'.")

    if not base_keys:
        raise SystemExit("Error: at least one base is required.")
    primary = COMPOSE_BASES[base_keys[0]]
    for bk in base_keys[1:]:
        b_other = COMPOSE_BASES[bk]
        if b_other["vs"] != primary["vs"] or b_other["ps"] != primary["ps"]:
            raise SystemExit(
                f"Error: incompatible bases '{base_keys[0]}' ({primary['vs']}/{primary['ps']}) and "
                f"'{bk}' ({b_other['vs']}/{b_other['ps']}) cannot be merged into one Effect."
            )
    if dom_keys and primary["vs"] != "VS_maliang_standard":
        raise SystemExit(f"Error: domain atoms ({', '.join(dom_keys)}) require VS_maliang_standard, but base '{base_keys[0]}' uses {primary['vs']}.")
    if lay_keys and primary["ps"] != "PS_maliang_pbr":
        raise SystemExit(f"Error: PBR layer atoms ({', '.join(lay_keys)}) require PS_maliang_pbr, but base '{base_keys[0]}' uses {primary['ps']}.")
    eff: dict = {"VertexShader": primary["vs"], "PixelShader": primary["ps"]}
    for k in ("blend", "rs", "ds"):
        field = {"blend": "BlendState", "rs": "RasterizerState", "ds": "DepthStencilState"}[k]
        if k in primary:
            eff[field] = primary[k]

    defines: list[str] = []

    def add_def(d: str) -> None:
        tok = d.split()[0]
        for idx, existing in enumerate(defines):
            if existing.split()[0] == tok:
                defines[idx] = d
                return
        defines.append(d)

    for bk in base_keys:
        for d in COMPOSE_BASES[bk]["defs"]:
            add_def(d)

    for dk in dom_keys:
        dm = COMPOSE_DOMAINS[dk]
        for d in dm["defs"]:
            add_def(d)
        if dm.get("no_cull"):
            eff["RasterizerState"] = "maliang_no_cull"

    for lk in lay_keys:
        lm = COMPOSE_LAYERS[lk]
        for d in lm["defs"]:
            add_def(d)
        if lm.get("no_cull"):
            eff["RasterizerState"] = "maliang_no_cull"
        if "blend" in lm:
            eff["BlendState"] = lm["blend"]

    if any(m in defines for m in ("MALIANG_BRONZE_LACQUER", "MALIANG_JADE", "MALIANG_MYTHIC_SCALE", "MALIANG_COURT_PBR", "MALIANG_PORCELAIN_CRACKLE", "MALIANG_BURLEY_SSS", "MALIANG_WEINGARTEN_AA")):
        defines = [d for d in defines if d != "MALIANG_SKIP_CURVATURE"]

    eff["defines"] = defines
    reach = reachable_knobs(eff, bodies)
    for k, v in parse_kv_pairs(args.set):
        kb = resolve_knob(k, knob_map)
        if not kb["ov"]:
            raise SystemExit(f"Error: '{kb['name']}' is a global #define; use 'maliang.py config --set {kb['short']}={v}'.")
        if kb["name"] not in reach:
            raise SystemExit(f"Error: composed shader ({eff['VertexShader']}/{eff['PixelShader']}) does not read {kb['name']}.")
        add_def(f"{kb['ov']} {format_hlsl_val(v, kb['type'], kb['default'])}")

    blocks = [render_effect_block(args.name, eff, defines)]
    want_shadow = args.with_shadow if args.with_shadow is not None else primary.get("shadow", False)
    if want_shadow:
        sh_eff = companion_shadow(eff, bodies)
        blocks.append(render_effect_block(args.name + "Shadow", sh_eff, sh_eff["defines"]))

    eff_objs = [eff] + ([sh_eff] if want_shadow else [])
    includes = minimal_includes_for_effects(fx_dir, eff_objs)
    inc_str = "\n".join(f'\t"{inc}"' for inc in includes)
    shader_src = f"Includes = {{\n{inc_str}\n}}\n\n" + "\n\n".join(blocks) + "\n"

    if args.output:
        out_p = Path(args.output)
        out_p.parent.mkdir(parents=True, exist_ok=True)
        out_p.write_text(shader_src, encoding="utf-8", newline="\n")
        print(f"Composed {out_p} (domains={dom_keys or ['lbs']}, base={base_keys}, layers={lay_keys or ['none']}, shadow={'yes' if len(blocks) > 1 else 'no'})")
    else:
        sys.stdout.write(shader_src)
    return 0


def build_parser() -> argparse.ArgumentParser:
    p = argparse.ArgumentParser(
        prog="maliang.py",
        description="MaLiang Shader CLI — Zero-dependency preset composer, config manager, installer, cross-engine Track B patcher & auditor.",
    )
    p.add_argument("--fx-dir", help="Path to gfx/FX (or mod root). Auto-detected if omitted.")
    sub = p.add_subparsers(dest="cmd", required=True)

    p_ls = sub.add_parser("list", help="List available effects, aliases, knobs, or presets.")
    p_ls.add_argument("what", choices=["effects", "aliases", "knobs", "presets"])
    p_ls.add_argument("--search", "-s", help="Substring filter")
    p_ls.add_argument("--group", "-g", help="Knob prefix filter (e.g. VORTEX, PLEXUS, BLOOM, SILK)")
    p_ls.set_defaults(func=cmd_list)

    p_new = sub.add_parser("new", help="Generate a zero-comment per-effect local override (.shader) file.")
    p_new.add_argument("name", help="New Effect name (e.g. my_mod_azure_flame)")
    p_new.add_argument("--from", dest="base", required=True, help="Base Effect name or alias (e.g. flame, plexus_edges, silk)")
    p_new.add_argument("--set", action="append", default=[], help="Local override KEY=VALUE (e.g. FLAME_SPEED=1.45)")
    p_new.add_argument("--define", action="append", default=[], help="Extra PDXFX Define (e.g. MALIANG_TWIST_DEFORM)")
    p_new.add_argument("--with-shadow", dest="with_shadow", action="store_true", default=None, help="Force companion *Shadow effect")
    p_new.add_argument("--no-shadow", dest="with_shadow", action="store_false", help="Omit companion *Shadow effect")
    p_new.add_argument("-o", "--output", help="Write .shader to file instead of stdout")
    p_new.set_defaults(func=cmd_new)

    p_cfg = sub.add_parser("config", help="Inspect or update global knobs in maliang_user_config.fxh.")
    p_cfg.add_argument("--show", action="store_true", help="Print current live knob values")
    p_cfg.add_argument("--group", "-g", help="Knob prefix filter for --show (e.g. BLOOM, SILK)")
    p_cfg.add_argument("--set", action="append", default=[], help="Update knob KEY=VALUE (e.g. BLOOM_CHROMA_GATE=0.88)")
    p_cfg.add_argument("-o", "--output", help="Write to alternate path instead of in-place maliang_user_config.fxh")
    p_cfg.set_defaults(func=cmd_config)

    p_inst = sub.add_parser("install", help="Install MaLiang Track A + engine platform bridge into a mod.")
    p_inst.add_argument("--mod", required=True, help="Target Paradox mod root directory")
    p_inst.add_argument("--engine", default="ck3", choices=["ck3", "vic3", "eu5"], help="Target Clausewitz/Jomini engine")
    p_inst.add_argument("--with-map", action="store_true", help="Also install cross-engine maliang_map.shader (CK3 / Vic3 / EU5)")
    p_inst.add_argument("--modules", default="all", help="Install monolithic 'all' (default) or fast-compile subset: pbr,volumetric,particles,procedural")
    p_inst.add_argument("--effects", help="Comma-separated effect presets from presets/ (or 'all')")
    p_inst.add_argument("--dry-run", action="store_true", help="Preview copied files without modifying disk")
    p_inst.set_defaults(func=cmd_install)

    p_pat = sub.add_parser("patches", help="Generate/manage optional Track B vanilla patches for CK3, Vic3, or EU5.")
    p_pat.add_argument("action", choices=["status", "install", "remove"], help="Patch action")
    p_pat.add_argument("--engine", default="ck3", choices=["ck3", "vic3", "eu5"], help="Target game engine (default: ck3)")
    p_pat.add_argument("--modules", "-m", default="all", help="Comma-separated modules (CK3: B1-B5; Vic3/EU5: B1,B3,B4,B5; or all)")
    p_pat.add_argument("--mod", help="Target mod or optional submod root directory (defaults to repo root for status)")
    p_pat.add_argument("--game-dir", help="Path to game install root (auto-detected from Steam if omitted)")
    p_pat.add_argument("--dry-run", action="store_true", help="Preview patched/removed files without modifying disk")
    p_pat.add_argument("--adopt-existing", action="store_true", help="Register untracked, byte-identical legacy patches on install")
    p_pat.set_defaults(func=cmd_patches)

    p_grd = sub.add_parser("grade", help="Apply or list 3D-only global color grading presets (requires Track B B5).")
    p_grd.add_argument("preset", nargs="?", help=f"Preset name ({', '.join(GRADE_PRESETS)})")
    p_grd.add_argument("--list", dest="list_presets", action="store_true", help="List available 3D grading presets")
    p_grd.add_argument("--strength", type=float, help="Optional master GRADE_STRENGTH override (0.0..1.0)")
    p_grd.add_argument("--dry-run", action="store_true", help="Preview knob changes without modifying config file")
    p_grd.set_defaults(func=cmd_grade)

    p_aud = sub.add_parser("audit", help="Run zero-comment, knob-liveness, Effect/ML_OV_* reachability, and SPIR-V UB audit.")
    p_aud.add_argument("--presets-dir", help="Optional presets directory to audit")
    p_aud.set_defaults(func=cmd_audit)

    p_bn = sub.add_parser("bench", help="Compile & benchmark GPU instruction slots/VGPRs via FXC (SM50) or DXC (SM60).")
    p_bn.add_argument("--engine", default="ck3", choices=["ck3", "vic3", "eu5"], help="Target engine (default: ck3)")
    p_bn.add_argument("--stage", default="ps", choices=["ps", "vs"], help="Shader stage to benchmark (default: ps)")
    p_bn.add_argument("--effects", help="Comma-separated Effect names or aliases (defaults to representative suite)")
    p_bn.add_argument("--game-dir", help="Optional path to game install root (auto-detected from Steam)")
    p_bn.set_defaults(func=cmd_bench)

    p_cm = sub.add_parser("check-mod", help="Validate a mod's .asset & binary .mesh files against MaLiang shader contracts.")
    p_cm.add_argument("mod", help="Path to target Paradox mod root directory")
    p_cm.add_argument("--engine", default="ck3", choices=["ck3", "vic3", "eu5"], help="Target engine (default: ck3)")
    p_cm.add_argument("--dependency", action="append", default=[], help="Mod root supplying shaders (repeatable, lowest priority first)")
    p_cm.set_defaults(func=cmd_check_mod)

    p_co = sub.add_parser("compose", help="Declaratively compose a custom zero-comment .shader from MaLiang atomic primitives.")
    p_co.add_argument("name", nargs="?", help="New Effect name (e.g. my_wet_jade_armor)")
    p_co.add_argument("--list-atoms", action="store_true", help="List all composable Domain, Base, and Layer atoms")
    p_co.add_argument("--domain", help="Comma-separated domain atoms (e.g. dqs,pom,hex_tile,seam_aa,scroll,shatter)")
    p_co.add_argument("--base", default="silk", help="Base optical atom(s) (e.g. silk,jade,bronze,court,saber,ray_banner)")
    p_co.add_argument("--layer", help="Comma-separated stackable layer atoms (e.g. wet_coat,ink_outline,dissolve_burn)")
    p_co.add_argument("--set", action="append", default=[], help="Local override KEY=VALUE (e.g. WETNESS=0.90)")
    p_co.add_argument("--with-shadow", dest="with_shadow", action="store_true", default=None, help="Force companion *Shadow effect")
    p_co.add_argument("--no-shadow", dest="with_shadow", action="store_false", help="Omit companion *Shadow effect")
    p_co.add_argument("-o", "--output", help="Write .shader to file instead of stdout")
    p_co.set_defaults(func=cmd_compose)

    for parser in sub.choices.values():
        parser.add_argument("--fx-dir", default=argparse.SUPPRESS, help="Path to gfx/FX or mod root")
    return p


def main() -> int:
    args = build_parser().parse_args()
    return args.func(args)


if __name__ == "__main__":
    raise SystemExit(main())
