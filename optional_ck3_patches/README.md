# Optional CK3 Vanilla Shader Overrides (`Track B`: B1–B4)

> **Why this folder is separated from `gfx/FX/`:**
> Core `gfx/FX/` in MaLiang Shader contains **zero vanilla overrides** (pure Track A) and stays safe across Paradox updates and total-conversion mod stacks. Every file inside `optional_ck3_patches/` overrides a vanilla **Crusader Kings III** shader — keeping them decoupled lets you adopt only what you want, ship them as a separate optional submod, or drop them immediately when a new CK3 major DLC updates vanilla shaders.

---

## Independent Modules & CK3 Update Risk

| Module | Directory | Overridden Vanilla Files | Purpose | CK3 Patch Sensitivity |
| --- | --- | --- | --- | --- |
| **B1** | `B1_portrait_court/` | `jomini/portrait.shader`, `court_scene.shader` | Subsurface skin SSS, corneal optics, Marschner hair + A2C fix, Kulla-Conty + Charlie cloth sheen on vanilla portraits & Royal Court | **High** (Paradox frequently updates portrait/court shaders on major DLCs) |
| **B2** | `B2_map_fast_pbr/` | `pdxmesh.shader` | Map Fast-PBR (`1,759 → 887` PS slots, `-49.6%` ALU) controlled by `ML_CFG_VANILLA_MAP_FAST_PBR` | **High** (updated on map/terrain/climate patches) |
| **B3** | `B3_water_optics/` | `pdxwater.shader`, `river_surface.shader` | Beer-Lambert shallow/deep water & river absorption + dual-scale analytic wave sun glints | **Medium–High** (updated on map/water patches) |
| **B4** | `B4_chromatic_bloom/` | `jomini/gui_portrait.shader`, `jomini/downsample.shader` | Chroma-gated optical portrait & 3D scene bloom (glows saturated VFX while protecting white collars/beards) | **Low** (compact 319 + 86 lines; rarely touched by patches) |

> **Compatibility**: All 4 modules are **CK3 only** (do not copy into Victoria 3 or Europa Universalis V). Every module depends on core `gfx/FX/maliang/maliang_user_config.fxh` and `maliang_vanilla_core.fxh` from Track A.

---

## Usage

### Option 1 — Install / Remove Modules via Script (Recommended)

```powershell
# Check status against a mod folder (defaults to repo root if -TargetModDir is omitted)
powershell -ExecutionPolicy Bypass -File tools\maliang_optional_patches.ps1 -Action status -TargetModDir "path\to\your_ck3_mod"

# Install only B4 Chromatic Bloom (lowest update risk)
powershell -ExecutionPolicy Bypass -File tools\maliang_optional_patches.ps1 -Action install -Modules B4 -TargetModDir "path\to\your_ck3_mod"

# Install B1–B3 into a SEPARATE optional submod folder
powershell -ExecutionPolicy Bypass -File tools\maliang_optional_patches.ps1 -Action install -Modules B1,B2,B3 -TargetModDir "path\to\your_optional_submod"

# Remove B1–B3 cleanly while keeping Track A & B4 intact
powershell -ExecutionPolicy Bypass -File tools\maliang_optional_patches.ps1 -Action remove -Modules B1,B2,B3 -TargetModDir "path\to\your_ck3_mod"
```

### Option 2 — Manual Copy
Copy the `gfx/` folder from any desired `B1_*` / `B2_*` / `B3_*` / `B4_*` subfolder into your CK3 mod (or into an independent optional submod loaded **after** your main Track A mod).
