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
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import maliang_patcher as patcher  # noqa: E402

ALIASES = {
    "silk": "maliang_silk",
    "silk_dyn": "maliang_silk_dyn",
    "jade": "maliang_jade",
    "bronze": "maliang_bronze_lacquer",
    "scale": "maliang_mythic_scale",
    "hair": "maliang_hair",
    "skin": "maliang_skin",
    "eye": "maliang_eye",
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
    r"\b(?:void|bool|int|uint|float[234]?|float3x3|float4x4|PS_MALIANG_OUT|VS_OUTPUT_PDXMESHPORTRAIT)\s+(Maliang\w+)\s*\([^)]*\)\s*\{",
    re.S,
)


def repo_root() -> Path:
    return Path(__file__).resolve().parent.parent


def resolve_fx_dir(arg_fx_dir: str | None) -> Path:
    cands = [Path(arg_fx_dir).resolve(), Path(arg_fx_dir).resolve() / "gfx" / "FX"] if arg_fx_dir else [
        repo_root() / "gfx" / "FX",
        Path.cwd() / "gfx" / "FX",
    ]
    for p in cands:
        if (p / "maliang.shader").exists():
            return p
    raise SystemExit(f"Error: maliang.shader not found (checked {', '.join(str(c) for c in cands)}).")


def extract_brace_block(txt: str, start: int) -> tuple[str, int]:
    s, e = patcher.extract_brace_span(txt, start)
    return txt[s:e], e + 1


def parse_knobs(cfg_path: Path) -> list[dict]:
    txt = cfg_path.read_text(encoding="utf-8")
    knobs = []
    for m in re.finditer(r"^\s*#define\s+(ML_CFG_\w+)\s+([^\s]+)\s*$", txt, re.M):
        name, val = m.group(1), m.group(2)
        knobs.append({"name": name, "short": name[7:], "ov": None, "kind": "macro", "type": "int", "default": val})
    pat = re.compile(
        r"#ifdef\s+(ML_OV_\w+)\s+static\s+const\s+(float|int)\s+(ML_CFG_\w+)\s*=\s*\1;\s+"
        r"#else\s+static\s+const\s+\2\s+\3\s*=\s*([^;]+);\s+#endif",
        re.S,
    )
    for m in pat.finditer(txt):
        ov, typ, name, val = m.group(1), m.group(2), m.group(3), m.group(4).strip()
        knobs.append({"name": name, "short": name[7:], "ov": ov, "kind": "const", "type": typ, "default": val})
    return knobs


def parse_shader_includes(shader_path: Path) -> list[str]:
    m = re.search(r"Includes\s*=\s*\{([^}]*)\}", shader_path.read_text(encoding="utf-8"), re.S)
    if not m:
        raise SystemExit(f"Error: no Includes block found in {shader_path}")
    return re.findall(r'"([^"]+)"', m.group(1))


def parse_effects(shader_path: Path) -> dict[str, dict]:
    txt = shader_path.read_text(encoding="utf-8")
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


def reachable_knobs(eff: dict, bodies: dict[str, str]) -> set[str]:
    seen: set[str] = set()
    stack = [eff[k] for k in ("VertexShader", "PixelShader") if k in eff]
    found: set[str] = set()
    while stack:
        cur = stack.pop()
        if cur in seen or cur not in bodies:
            continue
        seen.add(cur)
        body = bodies[cur]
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
    s = val_str.strip()
    try:
        num = float(s.rstrip("fF"))
    except ValueError:
        raise SystemExit(f"Error: expected {typ} value, got '{val_str}'")
    if typ == "int":
        return str(int(round(num)))
    if re.search(r"\.\d{3,}f?$", default_str) or abs(num * 100 - round(num * 100)) > 1e-4:
        out = f"{num:.4f}".rstrip("0")
        return (out + "0" if out.endswith(".") else out) + "f"
    return f"{num:.2f}f"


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
            pat = re.compile(rf"(#else\s+static\s+const\s+(?:float|int)\s+{re.escape(name)}\s*=\s*)([^;]+)(;)", re.S)
            out, n = pat.subn(rf"\g<1>{fval}\g<3>", out, count=1)
        if n != 1:
            raise SystemExit(f"Error: failed to update {name}")
    return out


# ---------------- Subcommands ----------------

def cmd_list(args: argparse.Namespace) -> int:
    fx_dir = resolve_fx_dir(args.fx_dir)
    q = (args.search or "").lower()
    grp = (args.group or "").upper()

    if args.what == "aliases":
        print(f"Short aliases ({len(ALIASES)}):")
        for k, v in sorted(ALIASES.items()):
            if not q or q in k.lower() or q in v.lower():
                print(f"  {k:16s} -> {v}")
        return 0

    if args.what == "effects":
        effects = parse_effects(fx_dir / "maliang.shader")
        names = [n for n in effects if not n.endswith("Shadow") and (not q or q in n.lower())]
        print(f"Effects in {fx_dir / 'maliang.shader'} ({len(names)} shown, excluding *Shadow):")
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


def cmd_new(args: argparse.Namespace) -> int:
    fx_dir = resolve_fx_dir(args.fx_dir)
    if not re.match(r"^[A-Za-z_]\w*$", args.name):
        raise SystemExit(f"Error: invalid Effect identifier '{args.name}'")

    effects = parse_effects(fx_dir / "maliang.shader")
    base_key = ALIASES.get(args.base.lower(), args.base)
    if base_key not in effects:
        sugg = difflib.get_close_matches(args.base, list(ALIASES) + list(effects), n=5)
        raise SystemExit(f"Error: unknown base effect '{args.base}'. Close matches: {', '.join(sugg)}")

    knobs = parse_knobs(fx_dir / "maliang" / "maliang_user_config.fxh")
    knob_map = {k["name"]: k for k in knobs}
    _, _, _, bodies = collect_shader_symbols(sorted((fx_dir / "maliang").glob("*.fxh")))

    base_eff = effects[base_key]
    base_reach = reachable_knobs(base_eff, bodies)
    defines: list[str] = list(base_eff["defines"])

    def set_define(macro_name: str, macro_val: str | None) -> None:
        nonlocal defines
        defines = [d for d in defines if d.split()[0] != macro_name]
        defines.append(f"{macro_name} {macro_val}" if macro_val is not None else macro_name)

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

    for raw_def in args.define or []:
        parts = raw_def.strip().split(None, 1)
        set_define(parts[0], parts[1] if len(parts) > 1 else None)

    blocks = [render_effect_block(args.name, base_eff, defines)]
    shadow_key = base_key + "Shadow"
    want_shadow = args.with_shadow if args.with_shadow is not None else (shadow_key in effects)
    if want_shadow and shadow_key in effects:
        sh_eff = effects[shadow_key]
        sh_reach = reachable_knobs(sh_eff, bodies)
        sh_defs = list(sh_eff["defines"])
        for d in defines:
            tok = d.split()[0]
            if tok.startswith("ML_OV_") and ("ML_CFG_" + tok[6:]) in sh_reach:
                sh_defs = [x for x in sh_defs if x.split()[0] != tok]
                sh_defs.append(d)
        blocks.append(render_effect_block(args.name + "Shadow", sh_eff, sh_defs))

    includes = parse_shader_includes(fx_dir / "maliang.shader")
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
    fx_dir = resolve_fx_dir(args.fx_dir)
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

    final_text = update_config_text(cfg_path.read_text(encoding="utf-8"), updates)
    out_p = Path(args.output) if args.output else cfg_path
    out_p.parent.mkdir(parents=True, exist_ok=True)
    out_p.write_text(final_text, encoding="utf-8", newline="\n")
    print(f"Updated {out_p} ({len(updates)} knob(s) changed)")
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
        for fname in ("maliang.shader", "maliang_noise_lut.dds", "maliang_optics_lut.dds")
    ]
    if args.with_map:
        map_src = (src_fx / "maliang_map.shader") if engine == "ck3" else (root / "docs" / f"maliang_map_{engine}.shader")
        if not map_src.exists():
            raise SystemExit(f"Error: map shader template missing: {map_src}")
        map_dst = (dst_mod / "main_menu" / "gfx" / "FX" / "maliang_map.shader") if engine == "eu5" else (dst_fx / "maliang_map.shader")
        plan.append((map_src, map_dst))

    for fxh in sorted((src_fx / "maliang").glob("*.fxh")):
        plan.append((plat_src if fxh.name == "maliang_platform.fxh" else fxh, dst_ml / fxh.name))

    if args.effects:
        eff_dir = root / "presets"
        wanted = [x.strip() for x in args.effects.split(",") if x.strip()]
        eff_files = sorted(eff_dir.glob("*.shader")) if wanted == ["all"] else [
            eff_dir / (w if w.endswith(".shader") else f"{w}.shader") for w in wanted
        ]
        for ep in eff_files:
            if not ep.exists():
                raise SystemExit(f"Error: effect preset not found: {ep}")
            plan.append((ep, dst_fx / ep.name))

    if args.dry_run:
        print(f"[DRY-RUN] Would install {len(plan)} files for engine={engine.upper()} into {dst_fx}:")
        for s, d in plan:
            note = " (DepthBias=500)" if (engine == "eu5" and s.name == "maliang_states.fxh") else ""
            print(f"  {s.name:36s} -> {d.relative_to(dst_mod)}{note}")
        return 0

    dst_ml.mkdir(parents=True, exist_ok=True)
    for s, d in plan:
        d.parent.mkdir(parents=True, exist_ok=True)
        if engine == "eu5" and s.name == "maliang_states.fxh":
            txt = s.read_text(encoding="utf-8").replace("DepthBias = 40000", "DepthBias = 500")
            d.write_text(txt, encoding="utf-8", newline="\n")
        else:
            shutil.copy2(s, d)
    print(f"Installed MaLiang Track A ({len(plan)} files, engine={engine.upper()}) -> {dst_fx}")
    return 0


def cmd_patches(args: argparse.Namespace) -> int:
    root = repo_root()
    engine = args.engine.lower()
    avail = patcher.ENGINE_PATCHES[engine]
    if args.action in ("install", "remove") and not args.mod:
        raise SystemExit(f"Error: --mod is required for 'patches {args.action}' (to keep repo Track A clean).")

    dst_mod = Path(args.mod).resolve() if args.mod else root

    if args.action == "status":
        print(f"=== MaLiang v1.0 Track B Patches Status [{engine.upper()}] ({dst_mod}) ===")
        for key, (label, files) in avail.items():
            present = sum(1 for _, dst_rel, _ in files if (dst_mod / dst_rel).exists())
            state = "INSTALLED" if present == len(files) else ("NOT INSTALLED" if present == 0 else f"PARTIAL ({present}/{len(files)})")
            print(f"  [{state:13s}] {key} {label}")
        return 0

    selected = patcher.parse_modules(engine, args.modules)
    if args.action == "install":
        game_dir = patcher.find_game_dir(engine, args.game_dir)
        built = patcher.build_patches(engine, selected, game_dir)
        if args.dry_run:
            print(f"[DRY-RUN] Built {len(built)} {engine.upper()} Track B file(s) from {game_dir}:")
            for key, dst_rel, content in built:
                print(f"  [{key}] -> {dst_rel} ({len(content.splitlines())} lines)")
            return 0
        for key, dst_rel, content in built:
            dst = dst_mod / dst_rel
            dst.parent.mkdir(parents=True, exist_ok=True)
            dst.write_text(content, encoding="utf-8", newline="\n")
            print(f"  [PATCHED {key}] {dst_rel} ({len(content.splitlines())} lines)")
        print(f"Done ({engine.upper()} from {game_dir}). Ensure Track A core is installed in this mod or loaded before it.")
        return 0

    removed = 0
    for key in selected:
        _, files = avail[key]
        for _, dst_rel, _ in files:
            dst = dst_mod / dst_rel
            if dst.exists():
                if args.dry_run:
                    print(f"  [DRY-RUN REMOVE {key}] {dst_rel}")
                else:
                    dst.unlink()
                    print(f"  [REMOVED {key}] {dst_rel}")
                    cur = dst.parent
                    while cur != dst_mod and cur.exists() and not any(cur.iterdir()):
                        cur.rmdir()
                        cur = cur.parent
                removed += 1
    print(f"{'[DRY-RUN] ' if args.dry_run else ''}Removed {removed} {engine.upper()} Track B override file(s). Track A core remains intact.")
    return 0


def cmd_grade(args: argparse.Namespace) -> int:
    if args.list_presets or not args.preset:
        print(f"3D Color Grading Presets ({len(GRADE_PRESETS)}, requires Track B module B5, zero 2D UI impact):")
        for name, (desc, vals) in GRADE_PRESETS.items():
            print(f"  {name:16s} {desc}")
        return 0
    key = args.preset.strip().lower()
    if key not in GRADE_PRESETS:
        raise SystemExit(f"Error: unknown grading preset '{args.preset}'. Valid: {', '.join(GRADE_PRESETS)}")
    fx_dir = resolve_fx_dir(args.fx_dir)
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
    cfg_path.write_text(update_config_text(cfg_path.read_text(encoding="utf-8"), updates), encoding="utf-8")
    print(f"Applied 3D color grade preset '{key}' ({desc}) -> {cfg_path}")
    print("Run 'reloadfx all' in game console (ensure Track B module B5 is installed).")
    return 0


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
    ) if (root / "docs").exists() else []
    pdir = Path(args.presets_dir) if args.presets_dir else (root / "presets")
    preset_files = sorted(pdir.glob("*.shader")) if pdir.exists() else []

    # 1. Zero-comment + SPIR-V/GLSL static UB audit
    all_files = shader_files + fxh_files + tpl_files + preset_files
    for p in all_files:
        txt = p.read_text(encoding="utf-8")
        if "//" in txt or "/*" in txt:
            errors.append(f"[COMMENT] {p}: contains // or /* comment")
        for i, line in enumerate(txt.splitlines(), 1):
            s = line.lstrip()
            if s.startswith("#") and not patcher.DIRECTIVE_RE.match(s):
                errors.append(f"[HASH_COMMENT] {p}:{i}: {s[:60]}")
        if re.search(r"\bpow\s*\(\s*-", txt):
            errors.append(f"[SPIRV_UB] {p}: negative literal base in pow()")

    # 2. Knob liveness across Track A + Track B patcher
    knobs = parse_knobs(ml_dir / "maliang_user_config.fxh")
    knob_names = {k["name"] for k in knobs}
    ov_names = {k["ov"] for k in knobs if k["ov"]}
    corpus = "\n".join(p.read_text(encoding="utf-8") for p in fxh_files + shader_files if p.name != "maliang_user_config.fxh")
    patcher_py = Path(__file__).resolve().parent / "maliang_patcher.py"
    if patcher_py.exists():
        corpus += "\n" + patcher_py.read_text(encoding="utf-8")

    unused = sorted(n for n in knob_names if n not in corpus)
    if unused:
        errors.append(f"[UNUSED_KNOBS] {len(unused)} unused: {unused}")

    # 3. Validate Effects, shader entrypoints, states, and live ML_OV_* reachability
    valid_vs, valid_ps, valid_states, bodies = collect_shader_symbols(fxh_files)
    total_effects = 0
    for sp in [fx_dir / "maliang.shader"] + preset_files:
        effs = parse_effects(sp)
        total_effects += len(effs)
        for en, e in effs.items():
            vs, ps = e.get("VertexShader"), e.get("PixelShader")
            if vs and vs not in valid_vs:
                errors.append(f"[BAD_VS] {sp.name}::{en}: unknown VertexShader '{vs}'")
            if ps and ps not in valid_ps:
                errors.append(f"[BAD_PS] {sp.name}::{en}: unknown PixelShader '{ps}'")
            for st_key in ("BlendState", "RasterizerState", "DepthStencilState"):
                sv = e.get(st_key)
                if sv and sv not in valid_states:
                    errors.append(f"[BAD_STATE] {sp.name}::{en}: unknown {st_key} '{sv}'")
            reach = reachable_knobs(e, bodies)
            for d in e["defines"]:
                tok = d.split()[0]
                if tok.startswith("ML_OV_"):
                    if tok not in ov_names:
                        errors.append(f"[BAD_OV] {sp.name}::{en}: unknown local override '{tok}'")
                    elif ("ML_CFG_" + tok[6:]) not in reach:
                        errors.append(f"[DEAD_OV] {sp.name}::{en}: '{tok}' is not read by {vs}/{ps}")

    print(f"Audited {len(all_files)} shader/fxh/template/preset files | {len(knobs)} live knobs | {total_effects} Effects")
    if errors:
        for err in errors:
            print("  FAIL:", err)
        return 1
    print("AUDIT PASS: 0 errors, 0 comments, 100% knob, Effect & ML_OV_* reachability integrity.")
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
    p_pat.set_defaults(func=cmd_patches)

    p_grd = sub.add_parser("grade", help="Apply or list 3D-only global color grading presets (requires Track B B5).")
    p_grd.add_argument("preset", nargs="?", help=f"Preset name ({', '.join(GRADE_PRESETS)})")
    p_grd.add_argument("--list", dest="list_presets", action="store_true", help="List available 3D grading presets")
    p_grd.add_argument("--strength", type=float, help="Optional master GRADE_STRENGTH override (0.0..1.0)")
    p_grd.set_defaults(func=cmd_grade)

    p_aud = sub.add_parser("audit", help="Run zero-comment, knob-liveness, Effect/ML_OV_* reachability, and SPIR-V UB audit.")
    p_aud.add_argument("--presets-dir", help="Optional presets directory to audit")
    p_aud.set_defaults(func=cmd_audit)

    return p


def main() -> int:
    args = build_parser().parse_args()
    return args.func(args)


if __name__ == "__main__":
    raise SystemExit(main())
