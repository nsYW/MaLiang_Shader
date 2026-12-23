# MaLiang Shader v8.0 — Operation & Developer Manual

This manual covers two workflows:
1. **Players & Artists**: Installation, Track B toggle, live visual tuning in MaLiang Studio, and in-game `reloadfx all` hot-reload.
2. **Mod & Tech-Art Developers**: Composing custom shaders from the 15 `.fxh` primitive modules, mesh vertex attribute packing contracts, and porting across **CK3**, **Victoria 3**, and **Europa Universalis V (DX12 & Vulkan)**.

---

## 1. Repository Layout & Dual-Track Architecture

```text
gfx/FX/                                          # Core Track A (100% ZERO vanilla overrides)
├── maliang.shader                               # 110 PBR / Dynamics / GPU VFX Effects
├── maliang_map.shader                           # 6 CK3 Map Fast-PBR Effects (CK3 only)
├── maliang_noise_lut.dds                        # Prebaked 256×256 RGBA8 Curl+FBM LUT (9 mips)
├── maliang_optics_lut.dds                       # Prebaked 256×256 RGBA16F 8-Band Atlas (9 mips)
└── maliang/                                     # 15 orthogonal zero-comment modules (Section 4)

optional_ck3_patches/                            # Independent Optional Track B (CK3 only)
├── B1_portrait_court/gfx/FX/                    # jomini/portrait.shader + court_scene.shader
├── B2_map_fast_pbr/gfx/FX/                      # pdxmesh.shader (Map Fast-PBR ~50% ALU cut)
├── B3_water_optics/gfx/FX/                      # pdxwater.shader + river_surface.shader
└── B4_chromatic_bloom/gfx/FX/                   # jomini/gui_portrait.shader + jomini/downsample.shader
```

- **Track A (`gfx/FX/`, Zero Vanilla Overrides)**: Adds only `maliang*` files; safe across Paradox major DLC patches and total conversions.
- **Track B (`optional_ck3_patches/`, Decoupled CK3 Overrides)**: Because `B1`–`B3` override vanilla CK3 shaders that Paradox frequently edits in DLC updates, ship them as a separate optional submod or install/remove individual modules cleanly:

```powershell
# Inspect installed optional modules in a target mod
powershell -ExecutionPolicy Bypass -File tools\maliang_optional_patches.ps1 -Action status -TargetModDir "path\to\your_mod"
# Install only low-risk B4 Chromatic Bloom into your main mod
powershell -ExecutionPolicy Bypass -File tools\maliang_optional_patches.ps1 -Action install -Modules B4 -TargetModDir "path\to\your_mod"
# Install B1-B3 into a separate optional submod loaded AFTER your main mod
powershell -ExecutionPolicy Bypass -File tools\maliang_optional_patches.ps1 -Action install -Modules B1,B2,B3 -TargetModDir "path\to\your_optional_submod"
# Remove B1-B3 while leaving Track A untouched
powershell -ExecutionPolicy Bypass -File tools\maliang_optional_patches.ps1 -Action remove -Modules B1,B2,B3 -TargetModDir "path\to\your_mod"
```

---

## 2. Live Tuning with MaLiang Studio & Hot-Reload

1. Open `tools/maliang_studio.html` directly in any modern browser (offline single-file app; no Node or server needed).
2. Click **`EN` / `中文`** in the top-right bar to switch languages live without resetting sliders.
3. Four left-panel tabs organize all **101** live knobs:
   - **PBR Materials**: Silk Charlie sheen & dual-axis anisotropy, gold brocade micro-glint, jade Beer-Lambert SSS & 2-layer Snell parallax, bronze cavity patina, Airy thin-film scale iridescence, Marschner hair, ToneGuard, cloth wind waves, and analytic body SDF.
   - **Track B Overrides**: Vanilla portrait/court master weight, `ML_CFG_VANILLA_MAP_FAST_PBR` (`1` = Fast-PBR, `0` = vanilla path), water optics, and chroma-gated bloom controls.
   - **VFX Engine**: 11 live 3D Canvas preview topologies (Back Funnel Vortex, Full-Body Cyclone, Ground Converge, 3D Volume Cloud, Radial Expansion, **AE Plexus** lines/facets/3D primitives, **Multi-Bounce + Aux Splash + Trails**, **Trapcode Form Silk**, **Form 3D Kaleidospace Mandala**, **Stardust Black Hole + Shield**, and **PopcornFX Fire + Smoke**). Drag the canvas horizontally to orbit 360°.
   - **Cross-Game**: Switch between `CK3`, `VIC3`, and `EU5` to inspect and export a complete, engine-verified, zero-comment `maliang_platform.fxh`.
4. Click **Export `user_config.fxh`** and save over `gfx/FX/maliang/maliang_user_config.fxh`.
5. In-game (debug mode), open the console (`~`) and run:
   ```text
   reloadfx all
   ```
   Changes apply within 2–4 seconds without restarting. Use **Import `.fxh`** to reload existing configs.

> **Zero-Comment Rule**: All `.shader` and `.fxh` files must contain zero comments (`//`, `/* */`, or `#` comment lines) to prevent Clausewitz preprocessor edge cases. Studio exports follow this strictly.

---

## 3. Built-In Effects Reference

Assign any Effect name to a material's `shader = "..."` field in `.mesh` or `.asset`:

| Category | Effect Names | Purpose |
| --- | --- | --- |
| Cloth & Silk | `maliang_silk` / `maliang_silk_dyn` | Silk brocade PBR (`_dyn` adds analytic wind-wave cloth TBN + shadow sync) |
| Variations / CoA | `maliang_silk_varied` / `maliang_silk_coa` / `maliang_silk_coa_varied` | Full pattern variation & Coat-of-Arms support (preserves `UV2`) |
| Jade / Bronze / Scales | `maliang_jade` / `maliang_bronze_lacquer` / `maliang_mythic_scale` | Each ships with `_dyn` and `Shadow` variants |
| Character Core | `maliang_skin` / `maliang_skin_face` / `maliang_eye` / `maliang_hair` / `maliang_hair_opaque` / `maliang_feather_fur` | Subsurface skin SSS, corneal optics, Marschner hair & feathers |
| Royal Court | `maliang_court_pbr` / `maliang_court_pbr_selection` | Court prop bronze/lacquer PBR + hover highlight + selection ID |
| AE Plexus | `maliang_vfx_plexus_{astral,head,prism,bounce}_{nodes,edges,facets}` | 3D ray-traced node primitives, distance-gated filaments, Fresnel triangles |
| Aux Splash & Trails | `maliang_vfx_aux_bounce_sparks` / `maliang_vfx_trail_bounce` / `maliang_vfx_trail_firefly` | Exact floor-impact Aux burst sparks & time-lag analytic trails |
| Form & Black Hole | `maliang_vfx_form_silk` / `maliang_vfx_form_mandala` / `maliang_vfx_blackhole_core` / `maliang_vfx_blackhole_stream` | Fractal sand silk, 3D Kaleidospace mandala, Doppler-lensed Black Hole |
| PopcornFX Fire | `maliang_vfx_flame_tongue_{torch,hand,body}` + `maliang_vfx_spirit3d_{torch,hand,body}_flame` | Single-pass premultiplied 3D turbulent tongues + fire/smoke/ember plumes |
| Vortices / Arcs / Ink | `maliang_vfx_vortex_{taiji,astral,cyclone}_batch` / `maliang_vfx_lightning_{body,hand}` / `maliang_vfx_ink_wash` | Log-spiral vortices, strike-and-prune lightning, sumi-e ink clouds |
| Map (CK3 only) | `maliang_map_pbr` / `maliang_map_usercolor` / `maliang_map_terrain_snap` | Lightweight custom map asset PBR |

---

## 4. 15-Module Primitive Catalog & Composition Recipes

### Module Map

| File | Stage | Public Primitives / Entrypoints |
| --- | --- | --- |
| `maliang_user_config.fxh` | Shared | 101 `ML_CFG_*` constants, `MaliangEvalSizeCurve`, `MaliangEvalAlphaCurve` |
| `maliang_platform.fxh` | Shared | `MaliangTime`, `MaliangGetPortraitLightDir/Type`, `MaliangPackOutput`, `MaliangApplyOpacity`, `MaliangColorMaskBlend`, samplers, `ConstantBuffer(5)` |
| `maliang_states.fxh` | State | `maliang_no_cull`, `maliang_back_cull`, `maliang_shadow_rs`, `maliang_rt_opaque/alpha/additive/premul`, `maliang_alpha_to_coverage`, `maliang_depth_rw/ro` |
| `maliang_math.fxh` | Shared | `MaliangSafeNormalize`, `MaliangSafeAtan2`, `MaliangRotX/Y/Z`, `MaliangHash3`, `MaliangBeltramiCurl3D`, `MaliangCapsuleSDF`, `MaliangPortraitBodySDF`, `MaliangSoftBodyFade`, `MaliangHeadAvoidFade`, `MaliangDecodeQuad`, `MaliangBillboardBasis`, `MaliangHandFrame`, `MaliangToneGuard`, `MaliangPrismRimFast`, `MaliangBoxSDF`, `MaliangSegSDF`, `MaliangColorOverLife`, `MaliangSampleCurlCloud`, `MaliangSampleVolume3D`, `MaliangSharpenA2C` |
| `maliang_skinning.fxh` | VS | `MaliangLoadJointCols`, `MaliangSkinExactLBS` (cofactor normal + Frobenius volume push), `MaliangSkinPosOnly` |
| `maliang_dynamics.fxh` | VS | `MaliangRodriguesRMF`, `MaliangInwardRectify`, `MaliangApplyClothWaveTBN`, `MaliangApplyMicroMotion`, `MaliangCometEmitterWithVel`, `VS_maliang_standard/shadow/mesh_anim/ribbon` |
| `maliang_lighting.fxh` | PS | `MaliangSampleAiryDielectric/Bronze`, `MaliangSampleBrdfLut`, `MaliangSampleJadeBeer`, `MaliangSampleBlackbody`, `MaliangSampleSilkTint/JadeRim/Prism`, `MaliangComputeMicroGeoAndSpecAA`, `MaliangEvalClearcoat`, `MaliangEvalUnifiedIBL`, `MaliangEvalDirectLights` |
| `maliang_materials.fxh` | PS | `MaliangDCharlie`, `MaliangVNeubelt`, `MaliangGoldGlintFast`, `MaliangApplySilkBrocade`, `MaliangApplyHairFeather`, `MaliangJadeInteriorParallax`, `PS_maliang_pbr`, `PS_maliang_court_selection` |
| `maliang_physics.fxh` | Shared | `MaliangAnalyticBounceY`, `MaliangErraticDart`, `MaliangApplyShieldDeflect`, `MaliangPlexusTrajectoryEx`, `MaliangPlexusTrajectory` |
| `maliang_primitives.fxh` | PS | `MaliangEvalRaySphere`, `MaliangEvalRayCube`, `MaliangRenderPrimitive` |
| `maliang_plexus.fxh` | VS+PS | `VS/PS_maliang_plexus_{nodes,edges,facets}`, `VS/PS_maliang_aux_burst`, `VS/PS_maliang_trail` |
| `maliang_form.fxh` | VS+PS | `MaliangFormNoise3D`, `VS/PS_maliang_form`, `VS/PS_maliang_blackhole_stream`, `PS_maliang_blackhole_core` |
| `maliang_particles.fxh` | VS+PS | `VS_maliang_{billboard,orbit_quad,vortex}`, `PS_maliang_{vol_puff,sprite,comet,vortex}` |
| `maliang_vfx_special.fxh` | VS+PS | `VS/PS_maliang_{lightning,flame_tongue}`, `VS_maliang_vortex_shell`, `PS_maliang_{vfx_3d,uv_fx,veil_cloud,eye_vfx,turb_vortex,vortex_ribbon,constellation,godrays,ritual_ripple}` |
| `maliang_vanilla_core.fxh` | PS | Lightweight Track B helpers (`MaliangCoreSafeNorm`, `MaliangCoreToneGuard`, `MaliangCoreSpecAA`, `MaliangCoreSkin/Eye/Hair/Cloth/WaterEnhance`) |

### Composition Recipes

**Recipe A — 3D Curl-Displaced Blackbody Flame (5 lines)**
```hlsl
float T = MaliangTime() * ML_CFG_GLOBAL_SPEED;
float3 Curl = MaliangBeltramiCurl3D( Input.Position.xyz * 0.6f, T * 1.4f );
float3 Displaced = Input.Position.xyz + Curl * ( 4.0f * ML_CFG_GLOBAL_TURBULENCE );
float2 VolN = MaliangSampleVolume3D( MaliangNoiseLUT, float3( Input.UV0 * 2.0f - float2( 0.0f, T ), T * 0.8f ), 0.25f );
float3 ThermalRGB = MaliangSampleBlackbody( lerp( 1200.0f, 4200.0f, VolN.x ) );
```

**Recipe B — Shield-Deflected Ray-Traced 3D Particle**
```hlsl
float ShieldGraze;
float3 Pos = MaliangApplyShieldDeflect( RawLocalPos, 0.0f, ShieldGraze );
float ShapeA;
float3 ShapeRGB;
MaliangRenderPrimitive( ML_CFG_PRIMITIVE_MODE, CornerXY, Input.UV0, BaseCol, Hash3, T, ShieldGraze, DiffuseMap, ShapeA, ShapeRGB );
```

**Recipe C — Single-Pass Premultiplied Fire-to-Smoke (`BlendState = "maliang_rt_premul"`)**
```hlsl
float3 PremulRGB = EmissiveFlameRGB * FireMask + DarkSmokeRGB * SmokeAlpha;
float OutAlpha = saturate( SmokeAlpha + FireMask * 0.25f );
return MaliangPackOutput( float4( PremulRGB, OutAlpha ), float4( 1.0f, 1.0f, 1.0f, saturate( max( OutAlpha, FireMask ) * 8.0f ) ) );
```
Under `ONE / INV_SRC_ALPHA`, pixels with `OutAlpha → 0` add pure emissive light (fire), while pixels with `OutAlpha > 0` and dark `PremulRGB` smoothly occlude the background (charcoal smoke) in one draw call.

**Recipe D — Per-Effect Local Overrides (`ML_OV_*`) & AviUtl 93 Math Primitives (Zero Runtime Cost)**
- All 107 numeric parameters in `maliang_user_config.fxh` support compile-time per-effect overrides via `ML_CFG_* ↔ ML_OV_*`. Unspecified parameters inherit the global config; overridden ones affect ONLY that `Effect`:
```hlsl
Effect my_custom_getcolor_emblem
{
	VertexShader = "VS_maliang_getcolor"
	PixelShader = "PS_maliang_getcolor"
	BlendState = "maliang_rt_alpha"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "ML_OV_GLOBAL_SPEED 1.35f" "ML_OV_BEZIER_P1 0.10f" "ML_OV_BEZIER_P2 0.95f" "ML_OV_DELAY_STEP 0.24f" "ML_OV_GETCOLOR_DEPTH 24.0f" "ML_OV_TWIST_RATE 0.032f" }
}
```
- In MaLiang Studio's export panel, switch to **Per-Effect Override (`ML_OV_*`)** to auto-diff modified sliders against defaults and export standalone `.shader` blocks.
- Three ready-to-use AviUtl 93-inspired Effects ship out of the box: `maliang_vfx_getcolor_3d` (VS `PdxTex2DLod0` image-driven 3D solid particle relief + staggered Bezier wave), `maliang_vfx_pbr3d_bezier` (cubic-Bezier 3D spline trajectories with analytic tangent banking), and `maliang_vfx_pbr3d_slicer` (`MultiSlicer_P` staggered slice pop + axial `Twist` deformation).

---

## 5. Custom Mesh Vertex Packing Contract

1. **Analytic Cloth Dynamics (`MALIANG_CLOTH_DYN` + `MALIANG_UV1_EMBED`)**
   - `UV1.x = floor(ModeId) + ArcS * 0.98`:
     - `0`: Chest breathing
     - `1`: Wide sleeves (`Ls = 44 cm`)
     - `2`: Lower robe hem (`Ls = 72 cm`)
     - `3`: Flowing cloak/ribbon (`Ls = 78 cm`)
     - `4`: Hanging bead pendulum (`Lstr = 14 cm`)
     - `5`: Gravity-aligned jade pendant / tassel (Rodrigues RMF)
   - `UV1.y = PhaseSeed ∈ [0, 1]`.
   - When `MALIANG_UV1_EMBED` is enabled, add `(UV0 - 0.5) * 0.02` during export so the Paradox mesh exporter never welds vertices sharing the same `UV1`; `MaliangRecoverUV1()` strips it back cleanly.

2. **GPU Billboard Quads (`MaliangDecodeQuad`)**
   - Emit each particle as a tiny micro-quad (radius `0.08 cm`), storing `Normal.xy = Corner / sqrt(2)` (`Corner ∈ {(±1, ±1)}`).
   - Store `UV1 = BaseUV1 + Corner * 0.0004`: `BaseUV1.x` encodes phase or `floor(Layer/Orbit/ChildIdx) + Phase * 0.98`, and `BaseUV1.y` encodes half-size in cm.

3. **AE Plexus Candidate Edges & Facets**
   - **Edges**: 4-vertex quad per candidate pair; `Position = A0`, `Normal = normalize(B0 - A0)`, `UV1.x = length(B0 - A0)`, `UV1.y = EdgeSeed`, `UV0.x ∈ {0, 1}` (endpoint), `UV0.y ∈ {0, 1}` (ribbon side).
   - **Facets**: 3-vertex triangle; each corner stores its own anchor in `Position`, unit vectors to the other two anchors in `Normal` and `Tangent`, distances in `UV1.xy`, and barycentric coordinates `(0,0)` / `(1,0)` / `(0,1)` in `UV0.xy`.

4. **Portrait Coordinate Space Notes**
   - Default SDF and hand-anchor constants assume CK3 adult portrait scale in centimeters (`FloorY = 7 cm`, torso `Y ≈ 74–136 cm`, head `(0, 156, -2)`). Bind hand/fingertip VFX to `bn_r_fi_index3`; `MaliangHandFrame` projects `(-2.50, 0.20, 0)` along the live finger tip vector with pose-adaptive `DownDrop` so effects sit squarely on the fingertips in both idle arms-down and raised mudra poses. Adjust constants in `maliang_math.fxh` and `maliang_physics.fxh` for non-human rigs.

---

## 6. Cross-Engine Porting: CK3, Victoria 3 & EU5 (DX12 & Vulkan)

### Backend Compatibility Matrix

| Title | Graphics Backend | Track A (`maliang.shader` + 15 modules) | Track B & `maliang_map.shader` | Verification |
| --- | --- | --- | --- | --- |
| **Crusader Kings III** | DX11 | Native (default) | Native | FXC `/O3` 242/242 PASS |
| **Crusader Kings III** | Vulkan (`PDX_GLSL`) | Native (0 inverted `smoothstep`, 0 `rsqrt`, 0 `atan2(0,0)`) | Native | Full GLSL 4.50 static gate clean |
| **Victoria 3** | DX11 / Vulkan | Drop in `maliang_platform_vic3.fxh` | CK3 only (do not copy) | FXC bridge verified |
| **Europa Universalis V** | **DX12 & Vulkan (DXC SPIR-V)** | Drop in `maliang_platform_eu5.fxh` + `DepthBias = 500` (portraits/accessories/VFX) | CK3 only (EU5 maps use `pdx_mesh2`) | DXC 1.9 `vs_6_0`/`ps_6_0` 42/42 PASS |

### Europa Universalis V (DX12 & Vulkan) — 3-Step Setup

1. Copy only Track A: `maliang.shader`, `maliang_noise_lut.dds`, `maliang_optics_lut.dds`, and `maliang/*.fxh` (omit CK3 Track B overrides and `maliang_map.shader`).
2. Replace `gfx/FX/maliang/maliang_platform.fxh` with `docs/platform_templates/maliang_platform_eu5.fxh` (or export via MaLiang Studio → **Cross-Game → EU5**). It aligns all 5 verified EU5 engine differences:
   - Includes `"standardfuncsgfx.fxh"` and reads `_GCGlobalTime` in `MaliangTime()` (removes CK3-only `portrait_coa.fxh` & `shader_utility.fxh`).
   - Matches EU5 `ConstantBuffer(5)` (`LightDirT`, `PatternColorOverrides[16]`, `vCoaOffsetAndScale`) and `VS_OUTPUT_PDXMESHPORTRAIT` (`InstanceIndex : TEXCOORD7`, no `ShadowProj`).
   - Binds `MaliangNoiseLUT` / `MaliangOpticsLUT` at `Index = 13 / 14` (right after `CoatOfArms` at `Index = 12`, strictly inside Vulkan's guaranteed 16-sampler per-stage baseline).
   - `maliang_materials.fxh` automatically switches to EU5's 4-argument `ApplyVariationPatterns` and `Overlay(Diffuse.rgb, CoaCol.rgb)` when `MALIANG_ENGINE_EU5` is active.
3. In `gfx/FX/maliang/maliang_states.fxh`, change `maliang_shadow_rs` `DepthBias` from `40000` to `500` (EU5 warns values above `10000` cause shadows to fall through meshes).

> **EU5 Vulkan Technical Note**: EU5 compiles HLSL directly to DXIL (DX12) and **SPIR-V (Vulkan)** through bundled **DXC (`dxcompiler.dll`, SM 6.x)**. Every MaLiang v8.0 module is free of SPIR-V / GLSL 4.50 undefined behavior (~88 inverted `smoothstep` calls fixed, all `pow(neg, 2)` replaced with `x * x`, all `atan2` guarded, zero `rsqrt`, zero `PdxCalculateLod`, exact `VS_OUTPUT_PDXMESHSHADOWSTANDARD` stage matching). EU5 portraits still run on `cw/pdxmesh.fxh` (`VS_INPUT_PDXMESHSTANDARD`), so `maliang.shader` works directly; EU5 next-gen map units use bindless `cw/mesh2/pdx_mesh2.fxh`, where you can include MaLiang's pixel-stage optical helpers (`maliang_lighting.fxh`, `maliang_materials.fxh`) directly into custom map shaders.

### Victoria 3 — 2-Step Setup

1. Copy Track A only (skip Track B & `maliang_map.shader`).
2. Replace `gfx/FX/maliang/maliang_platform.fxh` with `docs/platform_templates/maliang_platform_vic3.fxh` (`"sharedconstants.fxh"`, `GlobalTime`, `LightDirT`, `PatternColorOverrides[16]`, `Index = 13 / 14`).

---

## 7. Troubleshooting

- **Edits don't appear in-game**: Verify you overwrote `gfx/FX/maliang/maliang_user_config.fxh` inside the active mod folder and executed `reloadfx all`.
- **Shader compile failure after manual edit**: Remove any `//`, `/* */`, or `#` comment lines; re-exporting from MaLiang Studio guarantees clean syntax.
- **White collars/beards glowing too brightly**: Raise `ML_CFG_BLOOM_CHROMA_GATE` (`0.78 → 0.88`) or `ML_CFG_BLOOM_THRESHOLD` in Studio's **Track B Overrides** tab.
- **Mod conflict or new CK3 DLC patch**: Run `tools\maliang_optional_patches.ps1 -Action remove -Modules B1,B2,B3 -TargetModDir "path\to\your_mod"` (or disable the separate B1–B3 submod in the launcher) while keeping 100% of Track A active.
