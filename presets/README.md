# MaLiang Effect Preset Library & Fast-Compile Modules · 马良特效配方库与模块化着色器

Ready-to-drop, zero-comment per-effect `ML_OV_*` local-override `.shader` recipes plus 4 optional fast-compile modular shaders (`presets/modules/`). Every file uses exact minimal `Includes` and is verified by `tools/maliang.py audit`, DX11 FXC (`/O3`), DXC SM 6.0, and Vulkan 1.1 SPIR-V (`spirv-val`).

Drop any preset `.shader` straight into your mod's `gfx/FX/` folder (`loading_screen/gfx/FX/` for EU5) and assign its `Effect` name in `.asset` / `.mesh` — **zero changes to global config and zero runtime overhead** (resolved at compile time via `ML_OV_*`).

## Per-Effect Recipes (`presets/`)

| File | Effect Name(s) | Base Module | Key Local Overrides |
| --- | --- | --- | --- |
| `fx_sacred_fire_azure.shader` | `fx_sacred_fire_azure` | Premultiplied 3D flame | Linear azure RGB (`ML_OV_FLAME_COLOR_A/B`, `FLAME_TINT_MIX=0.85`), faster turbulent flame |
| `fx_plexus_constellation_tight.shader` | `fx_plexus_tight_{nodes,edges,facets}` | 3D Plexus 3-pass web | Shortened `22 cm` edge / `20 cm` facet threshold, crisp `0.40` line width |
| `fx_vortex_taiji_storm.shader` | `fx_vortex_taiji_storm` | Log-spiral vortex batch | High swirl twist (`4.6`), deeper funnel (`24 cm`), fast spin |
| `fx_form_mandala_12fold.shader` | `fx_form_mandala_12fold` | Kaleidospace fractal field | 12-fold polar symmetry, deeper displacement (`18.5`) |
| `fx_blackhole_singularity.shader` | `fx_blackhole_singularity` | Black Hole tidal stream | Stronger pull (`0.48`), heavier twist (`6.8`) & tidal stretch (`3.1`) |
| `fx_getcolor_voxel_relief.shader` | `fx_getcolor_voxel_relief` | 3D image-driven relief | Deep 3D image-luminance relief (`26 cm`), tight scatter (`10`) |
| `fx_bezier_delay_ribbon.shader` | `fx_bezier_delay_ribbon` | Cubic Bezier + stagger | Snappy cubic easing (`P1=0.08, P2=0.96`), pronounced stagger (`0.24`) |
| `fx_slicer_twist_shatter.shader` | `fx_slicer_twist_shatter` | Multi-slice pop + twist | Wide slice spread (`12.5`), stronger axial twist (`0.045`) |
| `fx_silk_gold_brocade.shader` | `fx_silk_gold_brocade` (+`Shadow`) | Dynamic Silk PBR | Amplified LTC sheen (`1.35`), gold glint (`1.55`), wind wave (`1.25`) |
| `fx_jade_celadon_glow.shader` | `fx_jade_celadon_glow` (+`Shadow`) | Jade Beer-Lambert PBR | Deep mineral SSS (`1.45`) & interior Snell parallax (`1.38`) |

## Fast-Compile Modular Shaders (`presets/modules/`)

When a mod only needs a subset of MaLiang's 229 Effects, install modular shaders instead of monolithic `maliang.shader` to reduce the number of Effects compiled at startup (never place both `maliang.shader` and `presets/modules/*.shader` in the same `gfx/FX/` folder):

| Module | File | Includes | Contents |
| --- | --- | ---: | --- |
| `pbr` | `maliang_pbr.shader` | 10 `.fxh` | All PBR portrait/armor/cloth/jade/bronze/court/velvet/feather/teeth Effects + Shadows |
| `volumetric` | `maliang_vfx_volumetric.shader` | 13 `.fxh` | 3D volumetric clouds, 3D raytracing, black hole, liquid, gem, banner, orbit VFX |
| `particles` | `maliang_vfx_particles.shader` | 14 `.fxh` | GPU billboards, 3D Plexus webs, Aux bounce sparks, trails, vortices, fire/smoke |
| `procedural` | `maliang_vfx_procedural.shader` | 14 `.fxh` | Fractal sand/mandala fields, SDF blades, torus knots, Mir surfaces, scroll/shatter/VAT |

```bash
python tools/maliang.py install --mod "path/to/your_mod" --engine ck3 --modules pbr,volumetric
```

Keep the monolithic install for assets that explicitly name `maliang.shader`, or adjust their `shader_file` paths to the selected modules. Check the result with `python tools/maliang.py check-mod "path/to/your_mod" --engine ck3`. For shared shaders add `--dependency "path/to/shared_mod"`.

## Compose Your Own via CLI

```bash
python tools/maliang.py new my_mod_jade_flame --from flame \
  --set FLAME_COLOR_A=#11AAFF --set FLAME_TINT_MIX=0.85 --set FLAME_SPEED=1.4 \
  -o gfx/FX/my_mod_jade_flame.shader

python tools/maliang.py config --set BLOOM_CHROMA_GATE=0.88 --set SILK_SHEEN=1.20
python tools/maliang.py config --show --group FLAME
```
