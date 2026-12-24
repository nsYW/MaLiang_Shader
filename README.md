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
      <img src="docs/showcase_plexus_silk.png" width="100%" alt="Plexus 3D Web, Aux Bounce Sparks &amp; Silk/Jade PBR" /><br/>
      <sub><b>Plexus 3D Web + Aux Bounce Sparks + Silk &amp; Jade PBR</b><br/>Stateless distance-gated nodes/edges, analytic floor impact sparks, and LTC sheen silk</sub>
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

**MaLiang Shader** solves this strictly inside standard Vertex/Pixel Shader pipelines (`vs_5_0`/`ps_5_0` DX11 with **0 FXC register spills**, `vs_6_0`/`ps_6_0` DXC DX12 & Vulkan 1.1 SPIR-V validated by `spirv-val`, and `PDX_GLSL`), organized into **24 orthogonal `.fxh` modules** (including split PBR/VFX/Track B configs and the **5-Domain Orthogonal Atom Library** with **32 deduplicated single-pass atoms**) and **2 prebaked LUTs**, with **zero external runtime dependencies** and **zero shader comments**.

---

## Technical Innovations

### 1. High-Density 6-Band Optics + Blue-Noise Atlas (`maliang_optics_lut.dds` & `maliang_noise_lut.dds`)
One `256×256` RGBA16F **1-mip** texture (**524 KB — 33% less VRAM and zero cross-band mip bleed**) packs six physical optical integrals plus two `64×64` periodic Void-and-Cluster Blue Noise tiles in `.a`, paired with a `256×256` 9-mip $C^2$ Perlin + 3-octave inverted Worley cellular cloud + divergence-free curl LUT at zero extra sampler cost:
- **CIE 1931 32-Band Complex s/p-Polarized Airy Thin-Film Interference** (with exact $\pi$ phase inversion): drives structural iridescence on scales/feathers (`maliang_feather_irid`) and oxidized bronze patina; `.a` channels deliver 16-bit tiled blue noise for volumetric ray jitter.
- **4096-spp Heitz VNDF + Height-Correlated Smith G2 Split-Sum + Charlie Sheen + Kulla-Conty `E_avg`**: restores multiscatter energy across rough metals, silk, and lacquer.
- **Hero Character Materials & All-Light Clearcoat**:
  - **Pre-Integrated 6-Gaussian Penner Skin SSS (`maliang_skin` / `maliang_skin_face`)**: combines shadow-penumbra red scatter, scale-invariant `fwidth(GeoN)/fwidth(WorldPos)` curvature, and dual-lobe (85% epidermis / 15% sebum) specular in just **22 temp registers / 0 spills**.
  - **3-Lobe Cylindrical Marschner/Chiang Hair BSDF (`maliang_hair` / `maliang_hair_opaque`)**: azimuthal LUT `(N_R, N_TT, N_TRT, MultiEnv)` with colorless cuticle R reflection and logarithmic melanin TT/TRT across all lights in **523 PS slots / 23 temps**.
  - **Strict Dual-Surface Cornea/Iris Eye (`maliang_eye`)**: samples unrefracted iris mask before Snell corneal refraction, adding multi-light corneal catchlights on `GeoN`, concave iris contralateral caustics, sclera SSS, lower tear meniscus, and upper-lid AO.
  - **New Materials**: `maliang_velvet` (485 slots), `maliang_feather_irid` (564 slots), and `maliang_teeth` (505 slots), plus unified **all-light Clearcoat** with TIR coat darkening across jade, bronze lacquer, 12-light Royal Court (`30` temps), mythic scales, wet coats, and Ge-ware crackle porcelain.
- **5-Domain Orthogonal Atom Library (32 Single-Pass Atoms)**: shadow terminator softening, anisotropic GGX, analytical LTC sheen + SGGX microflake yarn, representative-point area lights, Song Ge-ware Voronoi crackle (`maliang_porcelain_ge`), Yohen Tenmoku 4-order Fraunhofer diffraction (`maliang_yohen_tenmoku`), backlit translucent lanterns (`maliang_lantern_thin`), ink-wash mineral pigments (`maliang_guofeng_ink`), cel shading (`maliang_cel_toon`), top-down snow/dust (`maliang_snow_armor`), seamless 3D TPMS Gyroid openwork (`maliang_gyroid_jade`), CMYK woodblock halftone (`maliang_woodblock_print`), 5-tap contrast-adaptive sharpening (`maliang_crisp_heraldry`), 5-step Relief POM (`maliang_relief_pom`), 3-tap Hex stochastic de-tiling (`maliang_court_hex_pbr`), 2-layer 8-neuron MLP neural brocade (`maliang_neural_brocade`), Beer-Lambert jade parallax, IGN sheer gauze (`maliang_silk_gauze`), and 5 full-body material morphs.

### 2. Exact Cofactor LBS / Dual-Quaternion DQS Skinning & Analytic `C¹` Cloth Waves
- Computes the exact 3×3 cofactor normal matrix directly from Clausewitz's packed `JointVertexMatrices` with Frobenius candy-wrapper volume restoration; ships built-in **Dual-Quaternion Skinning** (`maliang_silk_dqs`) and offline **HDR16F dual-row normal VAT playback** (`maliang_vfx_vat_cloth`).
- Sleeves, hems, ribbons, hanging beads, and Jacobian-exact Barr/page-curl/screw-motor deformers run purely in the VS with analytic partial-derivative TBN and **Rodrigues rotation-minimizing frames (RMF)** synchronized to the Shadow pass.

### 3. True 3D Volumetric Clouds, Camera-Ray Raytracing & Stateless GPU Particles (Zero Compute)
Every volumetric march, optical refraction, and particle simulation is evaluated in closed form with zero CPU updates and zero Compute Shaders:
- **True 3D Volumetric Cloud Raymarching (`maliang_vfx_volumetric_cloud*`)**: pairs closed ellipsoid proxy meshes (`maliang_mesh_packer.py volume`) with Void-and-Cluster blue-noise jitter, coarse-fine empty-space skipping (18 coarse / 24 fine steps), 3-step sun self-shadowing, 3-order normalized multi-scattering, forward-gated powder, `EnvironmentMap` sky/ground bounce coupling, isotropic Perlin-Worley cellular billows, and live skinned bone shift (`767` PS slots / `26` temps).
- **Real 3D Camera-Ray Effects**: Schwarzschild gravitational-lensing black hole with `EnvironmentMap` deflection, tilted dual-image accretion disk & $D^3$ relativistic Doppler beaming (`maliang_vfx_blackhole_core`, 289 slots), 4-step Newton-Raphson waving 3D banner (`maliang_vfx_ray_banner`, 249 slots), 2-bounce TIR gem dispersion fire (`maliang_vfx_gem_fire`), 4D $S^3$ Hopf fiber cage (`maliang_vfx_hopf_cage`), quartic Goursat crystal (`maliang_vfx_goursat_crystal`), single-quad parallax room (`maliang_vfx_interior_room`), and sloshing liquid vessel (`maliang_vfx_liquid_vessel`).
- **3D Plexus Webs, Multi-Bounce Aux Sparks, Trails & Premultiplied Fire-to-Smoke**: upgraded with 360° camera-frustum face avoidance (`MaliangFaceFrustumAvoid`), screen-pixel size clamping (`MaliangClampScreenSize`), bit-exact integer `pcg3d` hashing, horizon-free billboard basis, and customizable `float3` RGB flame/cloud/saber tint knobs.

### 4. Dual-Track Zero-Conflict Architecture, Modular Shaders & Tri-Game Platform Parity
- **Track A (`gfx/FX/`, Zero Vanilla Overrides)**: `maliang.shader` (**229 Effects**) + cross-engine **8-Effect** `maliang_map.shader` (incl. `maliang_map_skinned` + Shadow) + native **EU5 Bindless `cw/mesh2` PBR shader** (`docs/maliang_eu5_mesh2.shader`, 6 Effects) + **4 fast-compile modular shaders** (`presets/modules/maliang_{pbr,vfx_volumetric,vfx_particles,vfx_procedural}.shader` via `install --modules`).
- **Single-Source Platform Generator (`tools/build_platforms.py`)**: generates & parity-checks CK3 / Vic3 / EU5 platform headers with unified LUT slots (`NoiseLUT = Index 14`, `OpticsLUT = Index 15`) and namespaced state blocks for multi-mod isolation.
- **Track B (`tools/maliang_patcher.py`, Zero-Copy Live Patcher)**: patches local Steam vanilla shaders on the fly with strict anchor verification across CK3 (`B1`–`B5`, incl. `-49.6%` Map Fast-PBR & 3D-only AgX grading), Victoria 3 (`B1`/`B3`/`B4`/`B5`), and EU5 (`B1`/`B3`/`B4`/`B5`).

### 5. Bidirectional DCC / Texture Pipeline & DXC/SPIR-V CI Truth Gate
- **158 Live Knobs** across split `maliang_cfg_{pbr,vfx,trackb}.fxh` configs, supporting `#RRGGBB` (auto sRGB→linear) and `r,g,b` linear `float3` color overrides via CLI.
- **Zero-Dependency Bidirectional Mesh & Texture CLI (`tools/maliang_mesh_packer.py`)**:
  - `export-glb` / `import-glb`: lossless round-trip Paradox binary `@@b@` `.mesh` ↔ glTF 2.0 `.glb` preserving `UV1`, `TANGENT`, full bone `skeleton`, 4-weight `skin`, and `locator`s.
  - `pack-tex`: pure-Python PNG/TGA/DDS loader packing mipmapped Paradox `properties.dds` (`R=AO, G=Spec, B=Metal, A=Rough`) and `RRxG`-swizzled `normal.dds` (with optional `texconv` BC7).
  - Upgraded **Blender 3.6/4.x addon** and **Autodesk Maya 2020–2025 panel** with 3D Volume Proxy Shell generator and 1-click timeline VAT baking.
- **Compiler & CI Truth Gate**: **1,434 / 1,434** real CK3 (FXC) + Vic3 (FXC) + EU5 (DXC SM60) shader stages passing (`0` errors, `0` FXC spills), plus zero-proprietary `tests/mock_fx/` (`506 / 506` DXIL SM60 locally + Vulkan 1.1 SPIR-V + `spirv-val` in GitHub Actions CI) and a 16-test Python `unittest` suite.

---

## Measured DX11 Hardware Profile (`fxc.exe /O3`, 0/229 Spills)

| Shader / Effect | PS Slots | Temps | Spills | Tex Samples | Notes |
| --- | ---: | ---: | ---: | ---: | --- |
| `maliang_silk` (Track A) | **951** | **32** | **0** | 11 | EON diffuse + LTC sheen + SGGX yarn + Aniso GGX |
| `maliang_skin` (Track A) | 1,203 | **22** | **0** | 49 | Pre-integrated 6-Gaussian Penner SSS + penumbra scatter + dual-lobe spec |
| `maliang_hair` (Track A) | **523** | **23** | **0** | 10 | 3-lobe cylindrical Marschner/Chiang azimuthal LUT BSDF |
| `maliang_eye` (Track A) | **669** | 33 | **0** | 14 | Dual-surface Snell cornea refraction + concave iris caustics + tear meniscus |
| `maliang_velvet` (New) | **485** | **24** | **0** | 7 | Dual-lobe Charlie/LTC velvet sheen + micro-weave |
| `maliang_feather_irid` (New) | **564** | **31** | **0** | 9 | 32-band Airy dielectric iridescence + anisotropic barb specular |
| `maliang_teeth` (New) | **505** | **23** | **0** | 11 | Oral-cavity occlusion + enamel clearcoat + dentin SSS |
| `maliang_jade` (Track A) | **754** | 35 | **0** | 15 | Beer-Lambert jade + hoisted Snell parallax + all-light clearcoat |
| `maliang_bronze_lacquer` (Track A) | **907** | 36 | **0** | 13 | Complex-IOR metallic Fresnel + Airy patina + all-light lacquer coat |
| `maliang_court_pbr` (Track A) | **754** | **30** | **0** | 19 | 12-light Royal Court area lights + all-light clearcoat + black-fabric floor |
| `maliang_porcelain_ge` (Track A) | **913** | **30** | **0** | 11 | Voronoi iron+gold crackle + diffusion SSS + all-light dual-lobe glaze |
| `maliang_vfx_volumetric_cloud` | **767** | **26** | **0** | 14 | Blue-noise 3D cloud march + empty-space skip + 3-step sun shadow + live bone SDF |
| `maliang_vfx_blackhole_core` | **289** | **9** | **0** | 3 | 3D camera-ray Schwarzschild lensing + tilted dual-image disk + Doppler |
| `maliang_vfx_ray_banner` | **249** | **10** | **0** | 1 | 3D camera-ray 4-step Newton-Raphson waving banner |
| `maliang_vfx_saber_blade` | **90** | **4** | **0** | 2 | Analytic SDF plasma blade + customizable RGB corona |
| `pdxmesh::snap_to_terrain` (Vanilla → **Fast-PBR**) | 1,759 → **887** | 23 → **13** | **0** | 53 → **38** | **-49.6% PS slots, -43% temps, -68% `sincos`** |

---

## Quick Start

1. Install Track A (`gfx/FX/maliang*`, zero vanilla overrides) for **CK3**, **Victoria 3**, or **EU5** in one command (pass `--modules pbr,volumetric` for fast-compile modular subsets; `--engine eu5 --with-map` also installs native `maliang_eu5_mesh2.shader`):
   ```bash
   python tools/maliang.py install --mod "path/to/your_mod" --engine ck3 --with-map
   # Or install only needed modules for faster startup & barbershop shader compile:
   python tools/maliang.py install --mod "path/to/your_mod" --engine ck3 --modules pbr,volumetric
   ```
2. *(Optional, CK3 / Victoria 3 / EU5)* Live-patch vanilla portrait/court (`B1`), CK3 map Fast-PBR (`B2`), water optics (`B3`), chromatic bloom (`B4`), or 3D-only global color grading (`B5`, zero 2D UI impact):
   ```bash
   python tools/maliang.py patches install --engine ck3  --modules B1,B2,B3,B4,B5 --mod "path/to/your_ck3_mod"
   python tools/maliang.py patches install --engine vic3 --modules B1,B3,B4,B5    --mod "path/to/your_vic3_mod"
   python tools/maliang.py patches install --engine eu5  --modules B1,B3,B4,B5    --mod "path/to/your_eu5_mod"
   python tools/maliang.py grade ancient_scroll --fx-dir "path/to/your_ck3_mod/gfx/FX"
   ```
3. Compose shaders, tune RGB/scalar knobs, convert skinned `.mesh ↔ .glb`, pack PBR textures, and audit (`reloadfx all` in game console for instant hot-reload):
   ```bash
   python tools/maliang.py compose my_wet_jade_armor --domain dqs,pom --base jade,bronze --layer wet_coat,ink_outline -o gfx/FX/my_wet_jade_armor.shader
   python tools/maliang.py config --set FLAME_COLOR_A=#11AAFF --set SILK_SHEEN=1.20
   python tools/maliang_mesh_packer.py export-glb my_unit.mesh -o my_unit.glb
   python tools/maliang_mesh_packer.py import-glb my_unit.glb -o my_unit_rebuilt.mesh --shader maliang_silk_dyn
   python tools/maliang_mesh_packer.py pack-tex --rough rough.png --metal metal.png --normal norm.png --out-properties out_properties.dds --out-normal out_normal.dds
   python tools/maliang.py audit
   python tools/maliang.py check-mod "path/to/your_mod" --engine ck3
   ```

For complete tri-game porting notes, vertex packing specs, and the 24-module catalog, see [docs/MANUAL_EN.md](docs/MANUAL_EN.md).

---

## License

MIT License — see [LICENSE](LICENSE). Free to include in any Paradox mod, total conversion, or shader library with attribution.
