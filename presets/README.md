# MaLiang Effect Preset Library · 马良特效配方库

Ready-to-drop, zero-comment per-effect `ML_OV_*` local-override `.shader` recipes. Every file is verified by `tools/maliang.py audit`, DX11 FXC (`/O3`), and DXC SM 6.0.

Drop any `.shader` straight into your mod's `gfx/FX/` folder (`loading_screen/gfx/FX/` for EU5) and assign its `Effect` name in `.asset` / `.mesh` — **zero changes to global `maliang_user_config.fxh` and zero runtime overhead** (resolved at compile time via `ML_OV_*`).

## Per-Effect Recipes (`presets/effects/`)

| File | Effect Name(s) | Base Module | Key Local Overrides |
| --- | --- | --- | --- |
| `fx_sacred_fire_azure.shader` | `fx_sacred_fire_azure` | PopcornFX premul 3D flame | Faster turbulent flame + boosted intensity & glow |
| `fx_plexus_constellation_tight.shader` | `fx_plexus_tight_{nodes,edges,facets}` | AE Plexus 3-pass web | Shortened `22 cm` edge / `20 cm` facet threshold, crisp `0.40` line width |
| `fx_vortex_taiji_storm.shader` | `fx_vortex_taiji_storm` | Log-spiral vortex batch | High swirl twist (`4.6`), deeper funnel (`24 cm`), fast spin |
| `fx_form_mandala_12fold.shader` | `fx_form_mandala_12fold` | Trapcode Form Kaleidospace | 12-fold polar symmetry, deeper displacement (`18.5`) |
| `fx_blackhole_singularity.shader` | `fx_blackhole_singularity` | Stardust Black Hole stream | Stronger pull (`0.48`), heavier twist (`6.8`) & tidal stretch (`3.1`) |
| `fx_getcolor_voxel_relief.shader` | `fx_getcolor_voxel_relief` | AviUtl 93 `GetColor-V2R` | Deep 3D image-luminance relief (`26 cm`), tight scatter (`10`) |
| `fx_bezier_delay_ribbon.shader` | `fx_bezier_delay_ribbon` | AviUtl 93 Cubic Bezier + Delay | Snappy cubic easing (`P1=0.08, P2=0.96`), pronounced stagger (`0.24`) |
| `fx_slicer_twist_shatter.shader` | `fx_slicer_twist_shatter` | AviUtl 93 `MultiSlicer_P` + Twist | Wide slice spread (`12.5`), stronger axial twist (`0.045`) |
| `fx_silk_gold_brocade.shader` | `fx_silk_gold_brocade` (+`Shadow`) | Dynamic Silk PBR | Amplified Charlie sheen (`1.35`), gold glint (`1.55`), wind wave (`1.25`) |
| `fx_jade_celadon_glow.shader` | `fx_jade_celadon_glow` (+`Shadow`) | Jade Beer-Lambert PBR | Deep mineral SSS (`1.45`) & interior Snell parallax (`1.38`) |

## Compose Your Own via CLI

```bash
python tools/maliang.py new my_mod_jade_flame --from flame \
  --set FLAME_SPEED=1.4 --set FLAME_INTENSITY=1.3 --set GLOBAL_GLOW=1.3 \
  -o gfx/FX/my_mod_jade_flame.shader

python tools/maliang.py config --set BLOOM_CHROMA_GATE=0.88 --set SILK_SHEEN=1.20
python tools/maliang.py config --show --group BLOOM
```
