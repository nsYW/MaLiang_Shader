#!/usr/bin/env python3
"""
MaLiang Shader CLI (Zero-Dependency Python 3 Stdlib)
- Single source of truth: parses live Effects from maliang.shader and live knobs from maliang_user_config.fxh.
- Generates zero-comment, PDXFX-canonical local-override .shader files (ML_OV_*), updates global configs,
  installs Track A + engine bridges (CK3 / Vic3 / EU5), and audits shader/preset integrity.
"""

import argparse
import difflib
import os
import re
import shutil
import sys
from pathlib import Path

ALIASES = {
    "silk": "maliang_silk",
    "silk_dyn": "maliang_silk_dyn",
    "jade": "maliang_jade",
    "bronze": "maliang_bronze_lacquer",
    "scale": "maliang_mythic_scale",
    "hair": "maliang_hair",
    "skin": "maliang_skin",
    "eye": "maliang_eye",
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
}

PRESET_INCLUDE_FALLBACK = [
    "maliang/maliang_user_config.fxh",
    "maliang/maliang_vanilla_core.fxh",
    "maliang/maliang_platform.fxh",
    "maliang/maliang_states.fxh",
    "maliang/maliang_math.fxh",
    "maliang/maliang_physics.fxh",
    "maliang/maliang_skinning.fxh",
    "maliang/maliang_dynamics.fxh",
    "maliang/maliang_lighting.fxh",
    "maliang/maliang_materials.fxh",
    "maliang/maliang_particles.fxh",
    "maliang/maliang_vfx_special.fxh",
    "maliang/maliang_primitives.fxh",
    "maliang/maliang_plexus.fxh",
    "maliang/maliang_form.fxh",
]


def repo_root() -> Path:
    return Path(__file__).resolve().parent.parent


def resolve_fx_dir(arg_fx_dir: str | None) -> Path:
    if arg_fx_dir:
        p = Path(arg_fx_dir).resolve()
        if (p / "maliang.shader").exists():
            return p
        if (p / "gfx" / "FX" / "maliang.shader").exists():
            return p / "gfx" / "FX"
        raise SystemExit(f"Error: maliang.shader not found under {p}")
    cand = repo_root() / "gfx" / "FX"
    if (cand / "maliang.shader").exists():
        return cand
    cwd_cand = Path.cwd() / "gfx" / "FX"
    if (cwd_cand / "maliang.shader").exists():
        return cwd_cand
    raise SystemExit("Error: cannot locate gfx/FX/maliang.shader (pass --fx-dir).")


def parse_knobs(cfg_path: Path) -> list[dict]:
    """Parse every ML_CFG_* knob (name, ov_name, type, default_str, numeric_val) from maliang_user_config.fxh."""
    txt = cfg_path.read_text(encoding="utf-8")
    knobs = []
    # Macro-only flags like #define ML_CFG_VANILLA_MAP_FAST_PBR 1
    for m in re.finditer(r"^\s*#define\s+(ML_CFG_\w+)\s+([^\s]+)\s*$", txt, re.M):
        name, val = m.group(1), m.group(2)
        knobs.append({
            "name": name,
            "short": name[len("ML_CFG_"):],
            "ov": None,
            "kind": "macro",
            "type": "int",
            "default": val,
            "num": float(val),
        })
    # #ifdef ML_OV_* ... static const <type> ML_CFG_* = <val>;
    pat = re.compile(
        r"#ifdef\s+(ML_OV_\w+)\s+"
        r"static\s+const\s+(float|int)\s+(ML_CFG_\w+)\s*=\s*\1;\s+"
        r"#else\s+"
        r"static\s+const\s+\2\s+\3\s*=\s*([^;]+);\s+"
        r"#endif",
        re.S,
    )
    for m in pat.finditer(txt):
        ov, typ, name, val = m.group(1), m.group(2), m.group(3), m.group(4).strip()
        num = float(val.rstrip("fF"))
        knobs.append({
            "name": name,
            "short": name[len("ML_CFG_"):],
            "ov": ov,
            "kind": "const",
            "type": typ,
            "default": val,
            "num": num,
        })
    return knobs


def parse_shader_includes(shader_path: Path) -> list[str]:
    txt = shader_path.read_text(encoding="utf-8")
    m = re.search(r"Includes\s*=\s*\{([^}]*)\}", txt, re.S)
    if not m:
        return list(PRESET_INCLUDE_FALLBACK)
    return re.findall(r'"([^"]+)"', m.group(1))


def parse_effects(shader_path: Path) -> dict[str, dict]:
    txt = shader_path.read_text(encoding="utf-8")
    effects = {}
    for m in re.finditer(r"\bEffect\s+(\w+)\s*\{", txt):
        name = m.group(1)
        start = m.end()
        depth = 1
        i = start
        while i < len(txt) and depth > 0:
            ch = txt[i]
            if ch == "{":
                depth += 1
            elif ch == "}":
                depth -= 1
            i += 1
        body = txt[start:i - 1]
        eff = {"name": name, "defines": []}
        for field in ("VertexShader", "PixelShader", "BlendState", "RasterizerState", "DepthStencilState"):
            fm = re.search(rf'\b{field}\s*=\s*"([^"]+)"', body)
            if fm:
                eff[field] = fm.group(1)
        dm = re.search(r"\bDefines\s*=\s*\{([^}]*)\}", body, re.S)
        if dm:
            eff["defines"] = re.findall(r'"([^"]+)"', dm.group(1))
        effects[name] = eff
    return effects


def resolve_knob(key: str, knob_map: dict[str, dict]) -> dict:
    raw = key.strip().upper()
    for cand in (raw, f"ML_CFG_{raw}", raw.replace("ML_OV_", "ML_CFG_")):
        if cand in knob_map:
            return knob_map[cand]
    all_shorts = [k["short"] for k in knob_map.values()]
    sugg = difflib.get_close_matches(raw.replace("ML_CFG_", "").replace("ML_OV_", ""), all_shorts, n=4)
    hint = f" Did you mean: {', '.join(sugg)}?" if sugg else ""
    raise SystemExit(f"Error: unknown knob '{key}'.{hint}")


def format_hlsl_val(val_str: str, typ: str, default_str: str = "") -> str:
    s = val_str.strip()
    if typ == "int":
        try:
            return str(int(round(float(s.rstrip("fF")))))
        except ValueError:
            raise SystemExit(f"Error: expected integer value, got '{val_str}'")
    try:
        num = float(s.rstrip("fF"))
    except ValueError:
        raise SystemExit(f"Error: expected float value, got '{val_str}'")
    # Preserve clean precision (2 decimals by default, 3 if needed or if default had 3)
    if re.search(r"\.\d{3,}f?$", default_str) or abs(num * 100 - round(num * 100)) > 1e-4:
        out = f"{num:.4f}".rstrip("0")
        if out.endswith("."):
            out += "0"
        return out + "f"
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
    for field in ("VertexShader", "PixelShader", "BlendState", "RasterizerState", "DepthStencilState"):
        if field in eff:
            lines.append(f'\t{field} = "{eff[field]}"')
    if defines:
        joined = " ".join(f'"{d}"' for d in defines)
        lines.append(f"\tDefines = {{ {joined} }}")
    lines.append("}")
    return "\n".join(lines)


def render_shader_file(includes: list[str], effect_blocks: list[str]) -> str:
    inc_str = "\n".join(f'\t"{inc}"' for inc in includes)
    return f"Includes = {{\n{inc_str}\n}}\n\n" + "\n\n".join(effect_blocks) + "\n"


def update_config_text(cfg_text: str, updates: dict[str, tuple[str, str]]) -> str:
    """Apply {ML_CFG_NAME: (kind, formatted_val)} updates cleanly to maliang_user_config.fxh text."""
    out = cfg_text
    for name, (kind, fval) in updates.items():
        if kind == "macro":
            new_out, n = re.subn(
                rf"(^\s*#define\s+{re.escape(name)}\s+)[^\s]+(\s*$)",
                rf"\g<1>{fval}\g<2>",
                out,
                count=1,
                flags=re.M,
            )
            if n != 1:
                raise SystemExit(f"Error: failed to update macro {name}")
            out = new_out
        else:
            pat = re.compile(
                rf"(#else\s+static\s+const\s+(?:float|int)\s+{re.escape(name)}\s*=\s*)([^;]+)(;)",
                re.S,
            )
            new_out, n = pat.subn(rf"\g<1>{fval}\g<3>", out, count=1)
            if n != 1:
                raise SystemExit(f"Error: failed to update knob {name}")
            out = new_out
    return out


# ---------------- Subcommands ----------------

def cmd_list(args: argparse.Namespace) -> int:
    fx_dir = resolve_fx_dir(args.fx_dir)
    what = args.what
    q = (args.search or "").lower()
    grp = (args.group or "").upper()

    if what == "aliases":
        print(f"Short aliases ({len(ALIASES)}):")
        for k, v in sorted(ALIASES.items()):
            if q and q not in k.lower() and q not in v.lower():
                continue
            print(f"  {k:16s} -> {v}")
        return 0

    if what == "effects":
        effects = parse_effects(fx_dir / "maliang.shader")
        names = [n for n in effects if not n.endswith("Shadow")]
        if q:
            names = [n for n in names if q in n.lower()]
        print(f"Effects in {fx_dir / 'maliang.shader'} ({len(names)} shown, excluding *Shadow):")
        for n in names:
            e = effects[n]
            sh = "+Shadow" if (n + "Shadow") in effects else ""
            print(f"  {n:38s} VS={e.get('VertexShader','-'):26s} PS={e.get('PixelShader','-'):24s} {sh}")
        return 0

    if what == "knobs":
        knobs = parse_knobs(fx_dir / "maliang" / "maliang_user_config.fxh")
        filtered = []
        for k in knobs:
            if grp and not k["short"].startswith(grp):
                continue
            if q and q not in k["name"].lower() and q not in (k["ov"] or "").lower():
                continue
            filtered.append(k)
        print(f"Live knobs ({len(filtered)}/{len(knobs)}):")
        for k in filtered:
            ov = k["ov"] or "(global #define only)"
            print(f"  {k['short']:28s} {k['type']:5s} default={k['default']:8s} override={ov}")
        return 0

    if what == "presets":
        pdir = repo_root() / "presets"
        if not pdir.exists():
            print("No presets/ directory found.")
            return 0
        cfgs = sorted((pdir / "configs").glob("*.fxh")) if (pdir / "configs").exists() else []
        effs = sorted((pdir / "effects").glob("*.shader")) if (pdir / "effects").exists() else []
        print(f"Global config presets ({len(cfgs)}):")
        for p in cfgs:
            print(f"  {p.stem:28s} {p.relative_to(repo_root())}")
        print(f"\nPer-effect local override presets ({len(effs)}):")
        for p in effs:
            en = list(parse_effects(p).keys())
            print(f"  {p.stem:32s} effects={', '.join(en)}")
        return 0

    raise SystemExit(f"Unknown list target: {what}")


def cmd_new(args: argparse.Namespace) -> int:
    fx_dir = resolve_fx_dir(args.fx_dir)
    if not re.match(r"^[A-Za-z_]\w*$", args.name):
        raise SystemExit(f"Error: invalid Effect identifier '{args.name}'")

    effects = parse_effects(fx_dir / "maliang.shader")
    base_key = ALIASES.get(args.base.lower(), args.base)
    if base_key not in effects:
        sugg = difflib.get_close_matches(args.base, list(ALIASES.keys()) + list(effects.keys()), n=5)
        raise SystemExit(f"Error: unknown base effect '{args.base}'. Close matches: {', '.join(sugg)}")

    knobs = parse_knobs(fx_dir / "maliang" / "maliang_user_config.fxh")
    knob_map = {k["name"]: k for k in knobs}

    base_eff = effects[base_key]
    # Merge defines: preserve base defines, replace if same macro name overridden
    defines: list[str] = list(base_eff["defines"])

    def set_define(macro_name: str, macro_val: str | None) -> None:
        nonlocal defines
        defines = [d for d in defines if d.split()[0] != macro_name]
        defines.append(f"{macro_name} {macro_val}" if macro_val is not None else macro_name)

    for k, v in parse_kv_pairs(args.set):
        kb = resolve_knob(k, knob_map)
        if not kb["ov"]:
            raise SystemExit(f"Error: '{kb['name']}' is a global #define flag; use 'maliang.py config --set {kb['short']}={v}' instead.")
        fval = format_hlsl_val(v, kb["type"], kb["default"])
        set_define(kb["ov"], fval)

    for raw_def in args.define or []:
        parts = raw_def.strip().split(None, 1)
        set_define(parts[0], parts[1] if len(parts) > 1 else None)

    blocks = [render_effect_block(args.name, base_eff, defines)]

    shadow_key = base_key + "Shadow"
    want_shadow = args.with_shadow if args.with_shadow is not None else (shadow_key in effects)
    if want_shadow and shadow_key in effects:
        sh_eff = effects[shadow_key]
        sh_defs = list(sh_eff["defines"])
        # Propagate dynamics overrides into shadow pass too when relevant
        for d in defines:
            if d.startswith("ML_OV_DYN_"):
                sh_defs = [x for x in sh_defs if x.split()[0] != d.split()[0]]
                sh_defs.append(d)
        blocks.append(render_effect_block(args.name + "Shadow", sh_eff, sh_defs))

    includes = parse_shader_includes(fx_dir / "maliang.shader")
    shader_src = render_shader_file(includes, blocks)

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
    cur_text = cfg_path.read_text(encoding="utf-8")
    knobs = parse_knobs(cfg_path)
    knob_map = {k["name"]: k for k in knobs}

    default_preset = repo_root() / "presets" / "configs" / "balanced_default.fxh"

    if args.diff:
        if not default_preset.exists():
            raise SystemExit(f"Error: baseline preset not found at {default_preset}")
        base_knobs = {k["name"]: k for k in parse_knobs(default_preset)}
        diffs = []
        for k in knobs:
            bk = base_knobs.get(k["name"])
            if bk and abs(k["num"] - bk["num"]) > 1e-6:
                diffs.append((k["short"], bk["default"], k["default"]))
        if not diffs:
            print("Config matches balanced_default (0 modified knobs).")
        else:
            print(f"Modified knobs vs balanced_default ({len(diffs)}):")
            for short, old_v, new_v in diffs:
                print(f"  {short:28s} {old_v:8s} -> {new_v}")
        return 0

    src_text = cur_text
    if args.reset:
        if not default_preset.exists():
            raise SystemExit(f"Error: baseline preset not found at {default_preset}")
        src_text = default_preset.read_text(encoding="utf-8")
    elif args.preset:
        p = repo_root() / "presets" / "configs" / f"{args.preset}.fxh"
        if not p.exists():
            avail = [x.stem for x in (repo_root() / "presets" / "configs").glob("*.fxh")]
            raise SystemExit(f"Error: config preset '{args.preset}' not found. Available: {', '.join(avail)}")
        src_text = p.read_text(encoding="utf-8")

    updates = {}
    for k, v in parse_kv_pairs(args.set):
        kb = resolve_knob(k, knob_map)
        fval = format_hlsl_val(v, kb["type"], kb["default"])
        updates[kb["name"]] = (kb["kind"], fval)

    if not args.reset and not args.preset and not updates:
        raise SystemExit("Nothing to do. Pass --preset <name>, --set KEY=VAL, --reset, or --diff.")

    final_text = update_config_text(src_text, updates)
    out_p = Path(args.output) if args.output else cfg_path
    out_p.parent.mkdir(parents=True, exist_ok=True)
    out_p.write_text(final_text, encoding="utf-8", newline="\n")
    print(f"Updated {out_p} (preset={args.preset or ('reset' if args.reset else 'in-place')}, overrides={len(updates)})")
    return 0


def cmd_install(args: argparse.Namespace) -> int:
    root = repo_root()
    src_fx = resolve_fx_dir(args.fx_dir)
    engine = args.engine.lower()
    if engine not in ("ck3", "vic3", "eu5"):
        raise SystemExit("Error: --engine must be one of ck3, vic3, eu5")

    plat_src = root / "docs" / "platform_templates" / f"maliang_platform_{engine}.fxh"
    if not plat_src.exists():
        raise SystemExit(f"Error: platform template missing: {plat_src}")

    dst_mod = Path(args.mod).resolve()
    dst_fx = dst_mod / "gfx" / "FX"
    dst_ml = dst_fx / "maliang"

    plan: list[tuple[Path, Path]] = []
    for fname in ("maliang.shader", "maliang_noise_lut.dds", "maliang_optics_lut.dds"):
        plan.append((src_fx / fname, dst_fx / fname))
    if args.with_map and (src_fx / "maliang_map.shader").exists():
        plan.append((src_fx / "maliang_map.shader", dst_fx / "maliang_map.shader"))

    for fxh in sorted((src_fx / "maliang").glob("*.fxh")):
        if fxh.name == "maliang_platform.fxh":
            plan.append((plat_src, dst_ml / "maliang_platform.fxh"))
        elif fxh.name == "maliang_user_config.fxh" and args.preset:
            p = root / "presets" / "configs" / f"{args.preset}.fxh"
            if not p.exists():
                raise SystemExit(f"Error: config preset '{args.preset}' not found.")
            plan.append((p, dst_ml / "maliang_user_config.fxh"))
        else:
            plan.append((fxh, dst_ml / fxh.name))

    if args.effects:
        eff_dir = root / "presets" / "effects"
        wanted = [x.strip() for x in args.effects.split(",") if x.strip()]
        if wanted == ["all"]:
            eff_files = sorted(eff_dir.glob("*.shader"))
        else:
            eff_files = []
            for w in wanted:
                ep = eff_dir / (w if w.endswith(".shader") else f"{w}.shader")
                if not ep.exists():
                    raise SystemExit(f"Error: effect preset '{w}' not found under {eff_dir}")
                eff_files.append(ep)
        for ep in eff_files:
            plan.append((ep, dst_fx / ep.name))

    if args.dry_run:
        print(f"[DRY-RUN] Would install {len(plan)} files for engine={engine.upper()} into {dst_fx}:")
        for s, d in plan:
            print(f"  {s.name:36s} -> {d.relative_to(dst_mod)}")
        return 0

    dst_ml.mkdir(parents=True, exist_ok=True)
    for s, d in plan:
        d.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(s, d)
    print(f"Installed MaLiang Track A ({len(plan)} files, engine={engine.upper()}) -> {dst_fx}")
    return 0


def cmd_audit(args: argparse.Namespace) -> int:
    fx_dir = resolve_fx_dir(args.fx_dir)
    ml_dir = fx_dir / "maliang"
    errors: list[str] = []

    shader_files = [fx_dir / "maliang.shader"]
    if (fx_dir / "maliang_map.shader").exists():
        shader_files.append(fx_dir / "maliang_map.shader")
    fxh_files = sorted(ml_dir.glob("*.fxh"))

    preset_files: list[Path] = []
    pdir = Path(args.presets_dir) if args.presets_dir else (repo_root() / "presets")
    if pdir.exists():
        preset_files.extend(sorted((pdir / "configs").glob("*.fxh")) if (pdir / "configs").exists() else [])
        preset_files.extend(sorted((pdir / "effects").glob("*.shader")) if (pdir / "effects").exists() else [])

    # 1. Zero-comment + SPIR-V/GLSL static UB audit
    all_files = shader_files + fxh_files + preset_files
    for p in all_files:
        txt = p.read_text(encoding="utf-8")
        if "//" in txt or "/*" in txt:
            errors.append(f"[COMMENT] {p}: contains // or /* comment")
        for i, line in enumerate(txt.splitlines(), 1):
            s = line.lstrip()
            if s.startswith("#") and not re.match(r"^#(if|ifdef|ifndef|elif|else|endif|define|undef|pragma)\b", s):
                errors.append(f"[HASH_COMMENT] {p}:{i}: {s[:60]}")
        if re.search(r"\bpow\s*\(\s*-", txt):
            errors.append(f"[SPIRV_UB] {p}: negative literal base in pow()")

    # 2. Knob liveness & ML_OV_* parity
    knobs = parse_knobs(ml_dir / "maliang_user_config.fxh")
    knob_names = {k["name"] for k in knobs}
    ov_names = {k["ov"] for k in knobs if k["ov"]}
    corpus = ""
    for p in fxh_files + shader_files:
        if p.name == "maliang_user_config.fxh":
            continue
        corpus += "\n" + p.read_text(encoding="utf-8")
    # Also check optional patches if present in repo
    opt_dir = repo_root() / "optional_ck3_patches"
    has_opt_patches = opt_dir.exists() and any(opt_dir.rglob("*.shader"))
    if has_opt_patches:
        for op in opt_dir.rglob("*.shader"):
            corpus += "\n" + op.read_text(encoding="utf-8")

    track_b_prefixes = ("ML_CFG_BLOOM_", "ML_CFG_VANILLA_", "ML_CFG_WATER_")
    unused = sorted(
        n for n in knob_names
        if n not in corpus and (has_opt_patches or not n.startswith(track_b_prefixes))
    )
    if unused:
        errors.append(f"[UNUSED_KNOBS] {len(unused)} unused: {unused}")

    # 3. Collect valid VS/PS/State symbols across all maliang/*.fxh
    valid_vs: set[str] = {"VertexPdxMeshStandardShadow"}
    valid_ps: set[str] = {"PixelPdxMeshStandardShadow"}
    valid_states: set[str] = set()
    for p in fxh_files:
        t = p.read_text(encoding="utf-8")
        for m in re.finditer(r"MainCode\s+(\w+)", t):
            n = m.group(1)
            if n.startswith("VS_"):
                valid_vs.add(n)
            elif n.startswith("PS_"):
                valid_ps.add(n)
        for m in re.finditer(r"(?:BlendState|RasterizerState|DepthStencilState)\s+(\w+)", t):
            valid_states.add(m.group(1))

    # 4. Validate every Effect in maliang.shader + presets/effects/*.shader
    check_shaders = [fx_dir / "maliang.shader"] + [p for p in preset_files if p.suffix == ".shader"]
    total_effects = 0
    for sp in check_shaders:
        effs = parse_effects(sp)
        total_effects += len(effs)
        for en, e in effs.items():
            vs = e.get("VertexShader")
            ps = e.get("PixelShader")
            if vs and vs not in valid_vs:
                errors.append(f"[BAD_VS] {sp.name}::{en}: unknown VertexShader '{vs}'")
            if ps and ps not in valid_ps:
                errors.append(f"[BAD_PS] {sp.name}::{en}: unknown PixelShader '{ps}'")
            for st_key in ("BlendState", "RasterizerState", "DepthStencilState"):
                sv = e.get(st_key)
                if sv and sv not in valid_states:
                    errors.append(f"[BAD_STATE] {sp.name}::{en}: unknown {st_key} '{sv}'")
            for d in e["defines"]:
                tok = d.split()[0]
                if tok.startswith("ML_OV_") and tok not in ov_names:
                    errors.append(f"[BAD_OV] {sp.name}::{en}: unknown local override '{tok}'")

    # 5. Validate config presets knob parity
    for cp in [p for p in preset_files if p.suffix == ".fxh"]:
        pknobs = {k["name"] for k in parse_knobs(cp)}
        if pknobs != knob_names:
            missing = sorted(knob_names - pknobs)
            extra = sorted(pknobs - knob_names)
            errors.append(f"[CONFIG_PARITY] {cp.name}: missing={missing} extra={extra}")

    print(f"Audited {len(all_files)} shader/fxh/preset files | {len(knobs)} live knobs | {total_effects} Effects")
    if errors:
        for e in errors:
            print("  FAIL:", e)
        return 1
    print("AUDIT PASS: 0 errors, 0 comments, 100% knob & Effect integrity.")
    return 0


def build_parser() -> argparse.ArgumentParser:
    p = argparse.ArgumentParser(
        prog="maliang.py",
        description="MaLiang Shader CLI — Zero-dependency preset composer, config manager, installer & auditor.",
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

    p_cfg = sub.add_parser("config", help="Apply global presets, update knobs, or diff maliang_user_config.fxh.")
    p_cfg.add_argument("--preset", help="Global preset name under presets/configs/ (e.g. xianqin_imperial)")
    p_cfg.add_argument("--set", action="append", default=[], help="Update knob KEY=VALUE (e.g. BLOOM_CHROMA_GATE=0.88)")
    p_cfg.add_argument("--reset", action="store_true", help="Reset to presets/configs/balanced_default.fxh")
    p_cfg.add_argument("--diff", action="store_true", help="Show knobs differing from balanced_default.fxh")
    p_cfg.add_argument("-o", "--output", help="Write to alternate path instead of in-place maliang_user_config.fxh")
    p_cfg.set_defaults(func=cmd_config)

    p_inst = sub.add_parser("install", help="Install MaLiang Track A + engine platform bridge into a mod.")
    p_inst.add_argument("--mod", required=True, help="Target Paradox mod root directory")
    p_inst.add_argument("--engine", default="ck3", choices=["ck3", "vic3", "eu5"], help="Target Clausewitz/Jomini engine")
    p_inst.add_argument("--with-map", action="store_true", help="Also copy maliang_map.shader (CK3 map models)")
    p_inst.add_argument("--preset", help="Install with a specific global config preset")
    p_inst.add_argument("--effects", help="Comma-separated effect presets from presets/effects/ (or 'all')")
    p_inst.add_argument("--dry-run", action="store_true", help="Preview copied files without modifying disk")
    p_inst.set_defaults(func=cmd_install)

    p_aud = sub.add_parser("audit", help="Run zero-comment, knob-parity, Effect-integrity, and SPIR-V UB audit.")
    p_aud.add_argument("--presets-dir", help="Optional presets directory to audit")
    p_aud.set_defaults(func=cmd_audit)

    return p


def main() -> int:
    parser = build_parser()
    args = parser.parse_args()
    return args.func(args)


if __name__ == "__main__":
    raise SystemExit(main())
