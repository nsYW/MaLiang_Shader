<p align="center">
  <img src="docs/thumbnail.png" width="256" height="256" alt="MaLiang Shader" />
</p>

<h1 align="center">MaLiang Shader · 马良着色器 v1.0</h1>

<p align="center">
  <strong>Modular PBR, Analytic Dynamics &amp; Stateless GPU VFX Shader Suite for Paradox Clausewitz / Jomini Games</strong><br/>
  Crusader Kings III (DX11 / Vulkan) · Victoria 3 (DX11 / Vulkan) · Europa Universalis V (DX12 / Vulkan)
</p>

<p align="center">
  <a href="README_CN.md">简体中文</a> ·
  <a href="docs/MANUAL_EN.md">Developer Manual (EN)</a> ·
  <a href="docs/MANUAL_CN.md">开发者手册 (中文)</a> ·
  <a href="presets/README.md">Preset Library &amp; CLI</a>
</p>

---

## In-Engine Showcase

<table>
  <tr>
    <td align="center" width="33%">
      <img src="docs/showcase_plexus_silk.png" width="100%" alt="AE Plexus 3D Web, Aux Bounce Sparks &amp; Silk/Jade PBR" /><br/>
      <sub><b>AE Plexus 3D Web + Aux Bounce Sparks + Silk &amp; Jade PBR</b><br/>Stateless distance-gated nodes/edges, analytic floor impact sparks, and Charlie sheen silk</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/showcase_runes_bloom.png" width="100%" alt="Orbiting Bamboo Slips &amp; Chroma-Gated Glyph Bloom" /><br/>
      <sub><b>Orbiting Relics + Emissive Runes + Chroma-Gated Bloom</b><br/>Vivid colored glyph glow with white collars &amp; skin protected from flashbang blowout</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/showcase_nuwa_scales.png" width="100%" alt="Mythic Scales, Bagua Halo Vortex, Eye VFX &amp; Body-SDF Mist" /><br/>
      <sub><b>Mythic Scales + Bagua Halo + Eye VFX + Body-SDF Mist</b><br/>Airy thin-film iridescence, glowing eyes, layered vortex aura, and soft portrait-SDF mist</sub>
    </td>
  </tr>
</table>

---

## Why MaLiang Exists

Clausewitz portrait and accessory shaders were never built for custom physics, procedural VFX, or layered material optics. There are no Compute Shaders in portrait passes, no persistent particle buffers, and vanilla `pdxmesh.shader` burns **1,759 PS instruction slots** on map assets while vanilla portraits fake skin scattering with flat emissive tints and clip alpha beards into jagged stairs.

**MaLiang Shader** fixes this strictly inside standard Vertex/Pixel Shader pipelines (`vs_5_0`/`ps_5_0` DX11, `vs_6_0`/`ps_6_0` DXC DX12 & Vulkan SPIR-V, and `PDX_GLSL`), split into **21 composable `.fxh` primitive modules** (anchored by the **5-Domain Orthogonal Atom Library**: `maliang_atom_{domain,field,optic,slab,radiance}.fxh` via umbrella `maliang_atoms.fxh`, totaling **32 deduplicated single-pass atoms**) and **2 prebaked LUTs**, with **zero external runtime dependencies** and **zero shader comments** to avoid Paradox preprocessor edge cases.

---

## Technical Innovations

### 1. Single-Fetch 8-Band Optics Atlas (`maliang_optics_lut.dds`)
One `256×256` RGBA16F texture packs eight optical models into horizontal UV bands, sampled at LOD0 with zero runtime integration:
- **Airy thin-film interference** for both dielectric iridescence (scales/feathers) and oxidized bronze patina.
- **5-Domain Orthogonal Atom Library (`maliang_atom_{domain,field,optic,slab,radiance}.fxh`)**: Distills academic graphics (2015–2026), AAA engines (UE5/Unity/Filament/Valve/AMD FidelityFX), film VFX (ILM MaterialX/OpenPBR, Wētā FX Manuka/Loki, Houdini VEX), AE/AviUtl NPR, single-pass black-tech, and applied geometry (Barr 1984, Weingarten tensor, PGA `R(3,0,1)`, Conformal Droste, 4D Hopf fibration, Poincaré `{7,3}` hyperbolic disk, Goursat quartics) into **32 composable single-pass atoms** with **zero compile-time overhead** when unused:
  - **Tier S Physical Upgrades (Always-On)**: **Estevez-Kulla (Disney 2019)** shadow terminator softening (`ML_CFG_SHADOW_TERMINATOR`), **Heitz (2014)** anisotropic GGX specular on silk/bronze/brocade, **Zeltner (SIGGRAPH 2022)** LTC fiber sheen (replaces Charlie + saves 1 LUT fetch!) + **Heitz (SIGGRAPH 2015)** SGGX microflake yarn BRDF, **Karis (2013)** Most Representative Point area lights on CK3 Royal Court, **Snell cornea dome refraction** (`ML_CFG_EYE_REFRACT`) on `maliang_eye`, **OpenPBR** TIR coat darkening (`MaliangAtomCoatDarkening`) inside `MaliangAtomWetness`, and **Stam (1996)** single-`sin(float4)` analytical 2×2 wave-Hessian RGB chromatic caustics in Track B `B3`.
  - **Zero-Cost Opt-In Materials & NPR**: Song Ge-ware Voronoi iron+gold crackle + **Christensen-Burley (2015)** normalized SSS + dual-lobe glaze (`maliang_porcelain_ge`), Song Yohen Tenmoku 4-order **Fraunhofer diffraction** + **Belcour (SIGGRAPH 2017)** analytical Airy thin-film (`maliang_yohen_tenmoku`), **OpenPBR thin-walled** backlit lanterns (`maliang_lantern_thin`), **Guofeng ShuiMo** FeiBai dry-brush & mineral slab (`maliang_guofeng_ink`), Anime/ArcSys cel terminator + angel ring (`maliang_cel_toon`, `maliang_cel_hair`), top-down snow/dust/moss height-lerp (`maliang_snow_armor`, `maliang_dust_statue`), 3D seamless **TPMS Gyroid** openwork carving (`maliang_gyroid_jade`), CMYK woodblock halftone (`maliang_woodblock_print`), **AMD FidelityFX CAS** 5-tap sharpening + sub-texel nearest AA + zero-texture `NormalMap.r` emissive (`maliang_crisp_heraldry`), Valve dual-phase flow maps (`maliang_flow_silk`), hex forcefield (`maliang_hex_shield`), holographic prism glitch (`maliang_holo_glitch`), and Jacobian-exact Barr/Conical-Page-Curl/PGA-Screw VS deformers (`maliang_barr_banner`, `maliang_page_curl`, `maliang_pga_relic`).
  - **Single-Pass Black-Tech & Applied Geometry Showcase**: Alyx-style sloshing **Liquid Vessel** (`maliang_vfx_liquid_vessel`, 269 PS slots), Spider-Man **Interior Mapping** (`maliang_vfx_interior_room`, 212 PS slots), 2-bounce TIR **Gem Dispersion Fire** (`maliang_vfx_gem_fire`, 314 PS slots), 8-slice IGN **Pocket Universe** (`maliang_vfx_pocket_universe`, 141 PS slots), **Anamorphic Optical Flare** (`maliang_vfx_optical_flare`, 142 PS slots), **Conformal Droste + Exact Quadratic Bézier Runes** (`maliang_vfx_droste_runes`, 331 PS slots), **4D Hopf Villarceau Cage** (`maliang_vfx_hopf_cage`, 170 PS slots), **Poincaré `{7,3}` Hyperbolic Mirror** (`maliang_vfx_hyperbolic_mirror`, 126 PS slots), and **Goursat Quartic Crystal** (`maliang_vfx_goursat_crystal`, 136 PS slots).
- **ILM MaterialX / OpenPBR + Wētā FX Manuka + Belcour (SIGGRAPH 2018) Atomic Slab Algebra**: Composes layered materials via closed-form Adding-Doubling (`SMaliangSlab`, `MaliangSlabLayer`, `MaliangSlabMix`), **ILM Gulbrandsen (2014)** exact complex-IOR metallic Fresnel (`ML_CFG_METAL_EDGE_TINT`), **Wētā FX Chiang** `R+TT+TRT` backlit dual-scattering hair/fur (`ML_CFG_HAIR_TT_SCATTER`), **Wētā Loki** porous wetness + water-film slab (`maliang_wet_bronze`, `maliang_wet_silk`, `ML_CFG_WETNESS`), and dual-lobe **Henyey-Greenstein** volumetric phase (`ML_CFG_VOLUME_HG_G`).
- **EON (JCGT 2025) Energy-Preserving Rough Diffuse + Deliot & Belcour (HPG 2023) $O(1)$ Dual-MIP Stochastic Microfacet Glints + Penner Curvature Skin SSS**: Replaces flat Lambert with Portsmouth/Kutz/Hill's energy-preserving rough diffuse (`ML_CFG_DIFFUSE_EON`), renders zoom-invariant constant-cost micro-sparkle on gold embroidery & gilded bronze, and computes curvature-modulated hemoglobin scattering across both Track A `maliang_skin` and Track B `B1`.
- **Kulla-Conty multiscatter BRDF + Charlie fabric sheen + Filament Anisotropic Bent IBL + Dual-Normal Clearcoat + Jimenez Multi-Bounce Colored AO + RNM micro-weave normals** restoring physical energy and crevice bounce on silk, lacquerware, and metals.
- **Tatarchuk 5-Step Relief POM (`maliang_relief_pom`) + Heitz & Neyret (HPG 2018) 3-Tap Hexagonal Stochastic De-Tiling (`maliang_court_hex_pbr`) + Kavan (TOG 2008) Dual-Quaternion Skinning (`maliang_silk_dqs`)**: Zero-extra-texture carved parallax + 2-step soft self-shadowing, zero-tiling floor/wall repetition via `PdxTex2DGrad`, and zero-collapse quaternion joint skinning with matching Shadow passes.
- **NVIDIA Neural Materials Tiny-MLP (`maliang_neural_brocade`)**: Real 2-layer 8-neuron neural BTF evaluated purely in HLSL (`float4x4` matmuls + ReLU, zero Tensor Cores) for view-dependent silk brocade, mother-of-pearl, and Jian-ware shimmer.
- **Beer-Lambert jade absorption** + 2-layer Snell-refracted interior parallax, **IGN blue-noise sheer silk gauze** (`maliang_silk_gauze`), **5 full-body material morphs** (`maliang_statue_{gold,jade,terracotta}`, `maliang_{frost,ember}_body`), and **burn-edge dissolve** (`maliang_vfx_dissolve_{burn,jade}`).
- **Planck blackbody thermal ramp** (`1,000 K – 12,000 K`), silk angle tint, jade rim tint, and prism dispersion.

### 2. Exact Cofactor LBS Skinning & Analytic `C¹` Cloth-Wave TBN
- Computes the exact 3×3 cofactor normal matrix directly from Clausewitz's packed `JointVertexMatrices` (3 `float4`s per bone), avoiding normal skew under non-uniform bone scales.
- Detects LBS candy-wrapper joint collapse via Frobenius norm ratio (`‖M_lbs‖² / Σ w_i‖M_i‖²`) and pushes collapsed vertices outward along the skinned normal.
- Drives sleeves, hems, ribbons, and hanging jade beads purely in the Vertex Shader with **analytic partial-derivative TBN reconstruction** (`∂Δ/∂s`, `∂Δ/∂u`) and **Rodrigues rotation-minimizing frames (RMF)** so moving fabric keeps physically accurate specular highlights and matching shadow silhouettes (`VS_maliang_shadow`).

### 3. Stateless GPU Particle & VFX Engine (Zero Compute Shaders)
Every dynamic simulation is solved in closed form from vertex attributes + time `T` — zero CPU updates, zero Ping-Pong buffers, zero frame-rate dependence:
- **AE Plexus (Lines & Facets)**: Edge and triangle meshes store neighbor offsets in `Normal`/`Tangent` + `UV1`. Both/all three endpoints evaluate the identical deterministic physics trajectory `MaliangPlexusTrajectory()`, smoothly connecting or culling edges and translucent Fresnel facets live by real-time 3D distance (`ML_CFG_PLEXUS_LINE_DIST` / `ML_CFG_PLEXUS_FACET_DIST`).
- **Analytic Multi-Bounce + Particular Aux + rikky Trails**: Piecewise-quadratic gravity bounces (`MaliangAnalyticBounceY`) compute exact first-impact time `FirstHitT` analytically so child Aux sparks (`VS_maliang_aux_burst`) erupt at the exact landing coordinate, while multi-segment trails (`VS_maliang_trail`) sample `T - Δt` directly with 3-stop Color-over-Life.
- **TNO-Inspired Analytical Ray-Traced & Anti-Aliased Atoms (`maliang_atoms.fxh`, `maliang_primitives.fxh`)**: Analytic **box-filtered periodic seam/grout integral AA** (`maliang_court_masonry_aa`, zero moiré at grazing distances), **4-step Newton-Raphson curved wave-surface ray intersection** with exact analytical ray-plane differential transfer (`maliang_vfx_ray_banner`, 221 PS slots on a single quad), boundary-only FBM erosion (`4*m*(1-m)`), plus **4× RGSS rotated-grid** ray-traced spheres, OBB wireframe cubes, and faceted crystals.
- **Taichi / Offline Physics VAT Playback (`maliang_vfx_vat_cloth` + `tools/maliang_vat_packer.py`)**: Bakes offline Taichi MPM/XPBD, Blender, Maya, or Houdini multi-frame cloth/shatter simulations into RGBA8/RGBA16F `.dds` Vertex Animation Textures + QuantTaichi 8+8-bit `UV1` packing for 120 FPS VS + Shadow playback with zero Compute Shaders.
- **AE & AviUtl Analytical VFX Suite**: Video Copilot **Saber** SDF plasma/thunder blade (`maliang_vfx_saber_{blade,thunder}`, 92 PS slots), Trapcode **Tao** $(3,5)$ torus-knot RMF tube (`maliang_vfx_tao_knot`), Trapcode **Mir** flat-faceted low-poly fractal terrain (`maliang_vfx_mir_surface`, 107 PS slots), Trapcode **Shine** 6-step radial volumetric rays (`maliang_vfx_shine_rays`), AviUtl **巻物展開** inextensible cylinder scroll unroll (`maliang_vfx_scroll_unroll`), **砕け散る** ballistic shatter & spring reassembly (`maliang_vfx_shatter` / `maliang_vfx_shatter_reassemble`), **σ轴** dry-brush ink outline (`maliang_ink_outline`), and AE **Deep Glow** 3-octave inverse-square portrait bloom (`B4`).
- **Trapcode Form & Stardust Deformers (`maliang_form.fxh`, `maliang_physics.fxh`)**: 2-octave 3D fractal sand-silk sheets, `N`-fold polar Kaleidospace mandalas, ellipsoidal body-shield tangential flow deflection, and a Doppler-shifted gravitational-lensing Black Hole.
- **PopcornFX-Style Single-Pass Fire-to-Smoke**: Uses premultiplied alpha (`BlendState maliang_rt_premul`: `ONE / INV_SRC_ALPHA`) so one draw pass outputs additive glowing blackbody flames at the base and alpha-blended dark charcoal smoke at the tips, deformed by 2-octave divergence-free Beltrami 3D curl fields (`181–201` PS slots, 4–5 temp registers).
- **Analytic Portrait Body+Head SDF**: Soft-fades mist and ribbons against a procedural torso capsule + head sphere so VFX wrap around characters without hard clipping planes.

### 4. Dual-Track Zero-Conflict Architecture & Cross-Engine Live Patcher
- **Track A (`gfx/FX/`, Zero Vanilla Conflict)**: `maliang.shader` (200 Effects) + cross-engine `maliang_map.shader` (6 unified map Fast-PBR Effects for **CK3 / Vic3 / EU5** via `--with-map`) + 21 `maliang/*.fxh` modules. Ships with **zero vanilla shader overrides** so it stays safe across Paradox DLC updates and total conversions.
- **Track B (`tools/maliang_patcher.py`, Zero-Copy Cross-Engine Live Vanilla Patcher)**: Instead of bundling stale static vanilla `.shader` copies, `python tools/maliang.py patches` reads your local Steam installation (CK3, Victoria 3, or EU5), strips comments, and injects zero-comment MaLiang hooks on the fly with strict anchor verification into any target mod or optional submod:
  - **CK3 (`B1`–`B5`, 8 shaders)**: Portrait & Royal Court (`B1`, with physical black-fabric floor & HDR relight), Map Fast-PBR (`B2`), Water/River Optics & Analytic Shallow Caustics (`B3`), Chromatic Bloom (`B4`), and 3D-Only Global Color Grading with **AgX Filmic Highlight Rolloff** (`B5`, zero 2D UI impact).
  - **Victoria 3 (`B1`, `B3`, `B4`, `B5`, 6 shaders)**: Portrait (`B1`), Water/River Optics & Shallow Caustics (`B3`), Chromatic Bloom (`B4`), and 3D-Only AgX Color Grading (`B5`).
  - **Europa Universalis V (`B1`, `B3`, `B4`, `B5`, 6 shaders)**: Portrait incl. CoA (`B1` → `loading_screen/gfx/FX/`), GBuffer Water/River Optics & Shallow Caustics pre-ice/snow/flatmap (`B3` → `main_menu/gfx/FX/`), Chromatic Bloom (`B4`), and 3D-Only AgX Color Grading (`B5` → `loading_screen/gfx/FX/`).
  - **Chroma-Gated Portrait Bloom (`B4`)**: Extracts saturated emissive VFX (`max(RGB) - min(RGB)`) while automatically gating out achromatic whites — vivid colored glow without turning white collars, beards, or skin into flashbangs.
  - **Map Fast-PBR (`B2`, CK3 only, `ML_CFG_VANILLA_MAP_FAST_PBR = 1`)**: Cuts `pdxmesh.shader` `snap_to_terrain` pixel shader cost in half while keeping winter snow and PBR shading.

### 5. Cross-Engine Isolation, Per-Effect Overrides &amp; Zero-Dependency CLI
- All Clausewitz/Jomini bindings (time uniform, CB5 layout, `LightDirT`, `VS_OUTPUT_PDXMESHPORTRAIT`, LUT slots, VS/PS `DiffuseMap`) live solely inside `maliang_platform.fxh`.
- **Two-Layer Configuration (`ML_CFG_*` + `ML_OV_*`)**: Every numeric knob in `maliang_user_config.fxh` is wrapped in `#ifdef ML_OV_*`, allowing per-Effect compile-time overrides inside standalone `.shader` files with **zero runtime cost** and zero modification to global defaults.
- **AviUtl 93 Motion Primitives**: Built-in `GetColor-V2R` (`VS_maliang_getcolor` sampling `DiffuseMap` at LOD0 for 3D image-driven particle relief), 3D cubic-Bezier spline paths + staggered `DelayMove`, and `MultiSlicer_P` + axial `Twist` deformation.
- Verified with **FXC (`/O3` SM 5.0)** & **Microsoft DXC (`vs_6_0` / `ps_6_0`)**: `100%` Track A (200 Effects + 10 cross-engine Map permutations + Shadow/DQS/VAT/Scroll/Shatter/Barr/PageCurl/PGA VS) + `49 / 49` CK3/Vic3/EU5 live-patched Track B permutations passing (`0` errors, `0` warnings, `0` comments, `150 / 150` live knobs); zero inverted `smoothstep`, zero `pow(neg, 2)`, zero unguarded `atan2(0,0)`, zero `rsqrt`, and uniform-flow derivatives for strict Vulkan SPIR-V & `PDX_GLSL` compliance.
- **Complete DCC-Agnostic Zero-Dependency Toolchain (`tools/` + `presets/` + `examples/`)**: 10 ready-to-drop `ML_OV_*` `.shader` recipes, unified CLI (`tools/maliang.py` incl. `compose` **17 × 28 × 31** declarative atomic recipe compiler, `bench` FXC/DXC instruction profiler, & `check-mod` `.asset`/binary `.mesh` validator), cross-engine Track B live patcher (`tools/maliang_patcher.py`), native **Blender 3.6/4.x** (`tools/maliang_blender_addon.py`) & **Autodesk Maya 2020–2025** (`tools/maliang_maya_packer.py`) packers, universal **`.mesh` / `.glb` / `.obj`** CLI packer (`tools/maliang_mesh_packer.py`), **Taichi / Offline Physics VAT & QuantTaichi Packer** (`tools/maliang_vat_packer.py`), reproducible DDS LUT baker (`tools/bake_luts.py`), and starter templates (`examples/`).

---

## Measured DX11 Hardware Profile (`fxc.exe /O3`)

| Shader / Effect | PS Slots | Temps | Tex Samples | Notes |
| --- | ---: | ---: | ---: | --- |
| `maliang_silk` (Track A) | **1,207** | 37 | **11** (-1 tex!) | EON + Zeltner LTC sheen + Heitz SGGX yarn + Aniso GGX + Disney terminator |
| `maliang_jade` (Track A) | **1,022** | 36 | 14 | Beer-Lambert jade + Snell parallax + Belcour polish slab + Disney terminator |
| `maliang_bronze_lacquer` (Track A) | **1,137** | 38 | 12 | ILM Gulbrandsen Fresnel + Aniso GGX + Airy patina + lacquer slab |
| `maliang_court_pbr` (Track A) | **1,010** | 30 | 12 | Multi-light Royal Court + Karis MRP area lights + black-fabric floor |
| `maliang_porcelain_ge` (Track A) | **1,227** | 30 | 10 | Voronoi iron+gold crackle + Burley SSS + Weingarten AA + dual-lobe glaze |
| `maliang_cel_toon` (Track A) | **344** | 12 | 8 | Anime/ArcSys cel terminator + SSS shadow band + rim (dead-code strips PBR!) |
| `maliang_vfx_liquid_vessel` | **269** | 10 | 1 | Single-pass sloshing elixir + meniscus + Jacobian caustics + Phasor swirl |
| `maliang_vfx_interior_room` | **212** | 13 | 3 | Single-pass parallax 3D palace room interior + Triplanar RNM |
| `maliang_vfx_gem_fire` | **314** | 11 | 5 | Convex dodecahedron 2-bounce TIR ray-trace + Cauchy spectral dispersion |
| `maliang_vfx_pocket_universe` | **141** | 8 | 3 | 8-slice IGN Kali fractal pocket universe + curl domain-warp nebula |
| `maliang_vfx_optical_flare` | **142** | 7 | 0 | Anamorphic lens streak + starburst + chromatic ghosting flare |
| `maliang_vfx_hyperbolic_mirror` | **126** | 6 | 0 | Poincaré `{7,3}` non-Euclidean hyperbolic tessellation mirror |
| `maliang_vfx_goursat_crystal` | **136** | 8 | 1 | Algebraic quartic Goursat crystal ray-trace + Beer-Lambert refraction |
| `maliang_vfx_ray_banner` | **221** | 10 | 1 | TNO 4-step Newton-Raphson 3D waving banner + ray-plane diff on 1 quad |
| `maliang_vfx_saber_blade` | **92** | 4 | 2 | `MaliangAtomCoronaGlow` SDF plasma blade + dual-octave turbulent corona |
| `pdxmesh::snap_to_terrain` (Vanilla → **Fast-PBR**) | 1,759 → **887** | 23 → **13** | 53 → **38** | **-49.6% PS slots, -43% temps, -68% `sincos`** |
| `maliang_map_pbr` (CK3 / Vic3 / EU5) | **328** / **585** | 11 / 15 | 15 | Cross-engine custom map models (DXC SM60 PASS on EU5) |

---

## Quick Start

1. Install Track A (`gfx/FX/maliang*`, zero vanilla overrides) for **CK3**, **Victoria 3**, or **EU5** in one command (for `--engine eu5`, this automatically targets `<mod>/loading_screen/gfx/FX/` and adjusts `DepthBias = 500`):
   ```bash
   python tools/maliang.py install --mod "path/to/your_mod" --engine ck3
   ```
2. *(Optional, CK3 / Victoria 3 / EU5)* Core `gfx/FX/` contains **zero vanilla overrides**. If you also want vanilla portrait/court (`B1`), CK3 map Fast-PBR (`B2`), water optics (`B3`), chromatic bloom (`B4`), or 3D-only global color grading (`B5`, zero 2D UI impact), live-patch them directly from your installed game files:
   ```bash
   python tools/maliang.py patches install --engine ck3  --modules B1,B2,B3,B4,B5 --mod "path/to/your_ck3_mod"
   python tools/maliang.py patches install --engine vic3 --modules B1,B3,B4,B5    --mod "path/to/your_vic3_mod"
   python tools/maliang.py patches install --engine eu5  --modules B1,B3,B4,B5    --mod "path/to/your_eu5_mod"
   python tools/maliang.py grade ancient_scroll --fx-dir "path/to/your_ck3_mod/gfx/FX"
   ```
3. Assign any built-in Effect (`shader = "maliang_silk"`, `shader = "maliang_vfx_plexus_astral_nodes"`) or drop in any preset from [presets/](presets/README.md).
4. Generate custom per-effect local overrides (`ML_OV_*`) or tune global knobs with `tools/maliang.py`, then run `reloadfx all` in the game console for instant real-engine hot-reload:
   ```bash
   python tools/maliang.py compose my_wet_jade_armor --domain dqs,pom --base jade,bronze --layer wet_coat,ink_outline -o gfx/FX/my_wet_jade_armor.shader
   python tools/maliang.py new my_azure_flame --from flame --set FLAME_SPEED=1.4 --set GLOBAL_GLOW=1.3 -o gfx/FX/my_azure_flame.shader
   python tools/maliang.py audit
   python tools/maliang.py bench --engine ck3
   python tools/maliang.py check-mod "path/to/your_mod" --engine ck3
   ```

For **Victoria 3** and **Europa Universalis V (DX12 / Vulkan)** details — including EU5's `loading_screen/` + `main_menu/` lifecycle VFS roots and manual setup notes — see [docs/MANUAL_EN.md](docs/MANUAL_EN.md).

---

## License

MIT License — see [LICENSE](LICENSE). Free to include in any Paradox mod, total conversion, or shader library with attribution.
