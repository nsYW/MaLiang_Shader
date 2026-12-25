# MaLiang Shader v1.0 — Operation & Developer Manual

This manual covers two workflows:
1. **Players & Artists**: Installation, per-effect recipes (`presets/`), zero-dependency CLI (`tools/maliang.py`), Track B toggling, and in-game `reloadfx all` hot-reload.
2. **Mod & Tech-Art Developers**: Composing custom shaders from the 24 orthogonal `.fxh` modules (split configs + 5-domain atom library with 32 single-pass atoms), bidirectional `.mesh ↔ .glb` + PBR texture packing, and porting across **CK3**, **Victoria 3**, and **Europa Universalis V (DX12, Vulkan & `cw/mesh2`)**.

---

## 1. Repository Layout & Dual-Track Architecture

```text
gfx/FX/                                          # Core Track A (100% ZERO vanilla overrides)
├── maliang.shader                               # 229 PBR / Volumetric / Hero Character / Atom / Procedural & Geometry VFX Effects
├── maliang_map.shader                           # 8 Cross-Engine Map Fast-PBR Effects (incl. maliang_map_skinned; Vic3/EU5 in docs/)
├── maliang_noise_lut.dds                        # Prebaked 256×256 A8R8G8B8 Perlin+Worley Cellular Cloud+Curl LUT (9 mips)
├── maliang_optics_lut.dds                       # Prebaked 256×256 RGBA16F 6-Band Optics + Dual 64×64 Blue Noise Atlas (1 mip / 524 KB)
└── maliang/                                     # 24 orthogonal zero-comment modules (split configs + 5-domain atoms + core)

presets/                                         # 10 ready-to-drop ML_OV_* recipes + 4 fast-compile modular shaders (presets/modules/)

tools/                                           # Zero-dependency Python 3 toolchain
├── maliang.py                                   # Unified CLI: list / new / compose / config / install / patches / grade / audit / bench / check-mod
├── build_platforms.py                           # Single-source CK3 / Vic3 / EU5 platform header generator & parity checker (--check)
├── maliang_patcher.py                           # Cross-engine Track B live vanilla patcher (CK3 / Vic3 / EU5)
├── maliang_mesh_packer.py                       # Bidirectional .mesh <-> .glb (skin/skeleton/locators), volume proxy, pack-tex, cloth, inspect
├── maliang_vat_packer.py                        # Offline Cloth / Shatter HDR16F dual-row VAT (.dds) & 8+8-bit UV1 packer
├── maliang_blender_addon.py                     # Blender 3.6/4.x N-panel addon (Cloth, Billboard, Plexus, Volume Proxy, Timeline VAT Baker)
├── maliang_maya_packer.py                       # Autodesk Maya 2020-2025 UI window (incl. Volume Proxy & Timeline VAT Baker)
└── bake_luts.py                                 # Reproducible 4096-spp optics + Void-and-Cluster blue noise + Perlin-Worley LUT baker

tests/                                           # Unit tests + zero-proprietary mock_fx DXC SM60 / Vulkan SPIR-V compile matrix
examples/                                        # Ready-to-drop starter assets, EU5 mesh2 snippet & tri-game mod descriptors
```

- **Track A (`gfx/FX/`, Zero Vanilla Overrides)**: Adds only `maliang*` files; safe across Paradox major DLC patches and total conversions.
- **Track B (`tools/maliang_patcher.py`, Zero-Copy Cross-Engine Live Vanilla Patcher)**: Instead of distributing static copies of vanilla shaders that rot every Paradox patch, `maliang.py patches` reads the installed vanilla shaders directly from your local Steam library (or `--game-dir`), strips all comments, and injects zero-comment MaLiang hooks with strict single-match anchor validation:
  - **CK3 (`gfx/FX/`)**: `B1` (`jomini/portrait.shader`, `court_scene.shader`), `B2` (`pdxmesh.shader` Map Fast-PBR), `B3` (`pdxwater.shader`, `river_surface.shader`), `B4` (`jomini/gui_portrait.shader`, `jomini/downsample.shader`), `B5` (`jomini/restorescene.shader` — 3D-only global color grading, zero 2D UI impact).
  - **Victoria 3 (`gfx/FX/`)**: `B1` (`jomini/portrait.shader`), `B3` (`pdxwater.shader`, `river_surface.shader`), `B4` (`jomini/gui_portrait.shader`, `jomini/downsample.shader`), `B5` (`jomini/restorescene.shader`). *(No `B2`: Vic3 `pdxmesh.shader` has no CK3 `MAP_LIGHTING_HACK` ALU bottleneck.)*
  - **Europa Universalis V (`loading_screen/gfx/FX/` & `main_menu/gfx/FX/`)**: `B1` (`loading_screen/gfx/FX/jomini/portrait.shader`, incl. `PS_attachment_coa`), `B3` (`main_menu/gfx/FX/pdxwater.shader`, `main_menu/gfx/FX/river_surface.shader`), `B4` (`loading_screen/gfx/FX/jomini/gui_portrait.shader`, `loading_screen/gfx/FX/jomini/downsample.shader`), `B5` (`loading_screen/gfx/FX/jomini/restorescene.shader`). *(No `B2`: EU5 map meshes use GBuffer + bindless `cw/mesh2`.)*

```bash
# Inspect installed Track B modules for a target mod (ck3 / vic3 / eu5)
python tools/maliang.py patches status --engine ck3 --mod "path/to/your_mod"
# Install low-risk B4 Chromatic Bloom into your main mod (auto-detects local Steam install)
python tools/maliang.py patches install --engine eu5 --modules B4 --mod "path/to/your_eu5_mod"
# Install B1-B3 into a separate optional submod loaded AFTER your main mod (or pass --game-dir)
python tools/maliang.py patches install --engine ck3  --modules B1,B2,B3 --mod "path/to/your_ck3_submod"
python tools/maliang.py patches install --engine vic3 --modules B1,B3    --mod "path/to/your_vic3_submod"
python tools/maliang.py patches install --engine eu5  --modules B1,B3    --mod "path/to/your_eu5_submod"
# Preview without writing (--dry-run), or remove modules while leaving Track A untouched
python tools/maliang.py patches remove --engine eu5 --modules B1,B3 --mod "path/to/your_eu5_submod"
```

---

## 2. Preset Library, CLI (`tools/maliang.py`) & In-Game Hot-Reload

MaLiang uses a **pure-code preset library + zero-dependency Python 3 CLI + native in-game hot-reload** workflow. The CLI reads Effects directly from `gfx/FX/maliang.shader` and all **158** live knobs from split `maliang_cfg_{pbr,vfx,trackb}.fxh` configs (including `#RRGGBB` / `r,g,b` linear `float3` color overrides).

```bash
# 1) Inspect built-in Effects, short aliases, 158 live knobs, and ready-to-drop presets
python tools/maliang.py list aliases
python tools/maliang.py list knobs --group FLAME
python tools/maliang.py list presets

# 2) One-command Track A + engine bridge install (ck3 / vic3 / eu5); use --modules for fast-compile subsets
python tools/maliang.py install --mod "path/to/your_mod" --engine ck3 --effects fx_sacred_fire_azure,fx_plexus_constellation_tight
python tools/maliang.py install --mod "path/to/your_mod" --engine ck3 --modules pbr,volumetric

# 3) Inspect/tweak global knobs (incl. #RRGGBB hex RGB) or apply a 3D-only color grading preset (requires B5)
python tools/maliang.py config --show --group BLOOM
python tools/maliang.py config --set FLAME_COLOR_A=#11AAFF --set BLOOM_CHROMA_GATE=0.88 --set SILK_SHEEN=1.22
python tools/maliang.py grade --list
python tools/maliang.py grade ancient_scroll

# 4) Declaratively compose custom shaders from 17×32×31 orthogonal atoms (auto-generates matching Shadow pass)
python tools/maliang.py compose --list-atoms
python tools/maliang.py compose my_wet_jade_armor --domain dqs,pom --base jade,bronze --layer wet_coat,ink_outline -o gfx/FX/my_wet_jade_armor.shader
#    or clone an existing Effect with ML_OV_* local overrides (zero runtime cost)
python tools/maliang.py new my_gold_silk --from silk_dyn --set SILK_SHEEN=1.35 --set SILK_GLINT=1.55 -o gfx/FX/my_gold_silk.shader

# 5) Run full static audit, FXC/DXC GPU micro-benchmark, and target mod .asset/.mesh contract validator
python tools/maliang.py audit
python tools/maliang.py bench --engine ck3 --stage ps
python tools/maliang.py check-mod "path/to/your_mod" --engine ck3
```

After editing configs or adding a preset `.shader`, open the in-game console (`~` in `-debug_mode`) and run:
```text
reloadfx all
```
Changes reload in 2–4 seconds with no restart. See [presets/README.md](../presets/README.md) for the full catalog of per-effect recipes.

> **Zero-Comment Rule**: All `.shader` and `.fxh` files must contain zero comments (`//`, `/* */`, or `#` comment lines) to prevent Clausewitz preprocessor edge cases. Files emitted by `maliang.py` enforce this automatically and `maliang.py audit` verifies every file.

---

## 3. Built-In Effects Reference

Assign any Effect name to a material's `shader = "..."` field in `.mesh` or `.asset`:

| Category | Effect Names | Purpose |
| --- | --- | --- |
| Cloth & Silk | `maliang_silk` / `maliang_silk_dyn` | Silk brocade PBR (`_dyn` adds analytic wind-wave cloth TBN + shadow sync) |
| Variations / CoA | `maliang_silk_varied` / `maliang_silk_coa` / `maliang_silk_coa_varied` | Full pattern variation & Coat-of-Arms support (preserves `UV2`) |
| Jade / Bronze / Scales | `maliang_jade` / `maliang_bronze_lacquer` / `maliang_mythic_scale` | Each ships with `_dyn` and `Shadow` variants |
| Character Core | `maliang_skin` / `maliang_skin_face` / `maliang_eye` / `maliang_hair` / `maliang_hair_opaque` / `maliang_velvet` / `maliang_feather_irid` / `maliang_teeth` | Penner pre-integrated skin SSS, dual-surface Snell eye, Marschner azimuthal hair, velvet, iridescent feathers & teeth |
| 3D Volumetric Clouds | `maliang_vfx_volumetric_cloud` / `maliang_vfx_volumetric_cloud_gold` / `maliang_vfx_volumetric_cloud_ziqi` / `maliang_vfx_volumetric_cloud_ink` | Blue-noise empty-space-skipping 3D cloud march + 3-step sun shadow + live bone SDF (with `volume` proxy shell) |
| Royal Court & Adv. PBR | `maliang_court_pbr` / `maliang_court_hex_pbr` / `maliang_relief_pom` / `maliang_silk_dqs` / `maliang_ink_outline` | Court PBR, Hex-Tiling, 5-step Relief POM, DQS skinning, dry-brush ink outline |
| Procedural VFX | `maliang_vfx_saber_{blade,thunder}` / `maliang_vfx_tao_knot` / `maliang_vfx_mir_surface` / `maliang_vfx_shine_rays` / `maliang_vfx_scroll_unroll` / `maliang_vfx_shatter` / `maliang_vfx_shatter_reassemble` | Analytic SDF plasma blades, torus-knot tube, faceted fractal terrain, radial rays, scroll unroll & shatter |
| 3D Plexus Web | `maliang_vfx_plexus_{astral,head,prism,bounce}_{nodes,edges,facets}` | 3D ray-traced node primitives, distance-gated filaments, Fresnel triangles |
| Aux Splash & Trails | `maliang_vfx_aux_bounce_sparks` / `maliang_vfx_trail_bounce` / `maliang_vfx_trail_firefly` | Exact floor-impact Aux burst sparks & time-lag analytic trails |
| Fractal Fields & Black Hole | `maliang_vfx_form_silk` / `maliang_vfx_form_mandala` / `maliang_vfx_blackhole_core` / `maliang_vfx_blackhole_stream` | Fractal sand silk, 3D Kaleidospace mandala, Doppler-lensed Black Hole |
| Premultiplied Fire | `maliang_vfx_flame_tongue_{torch,hand,body}` + `maliang_vfx_torch_flame` / `maliang_vfx_spirit3d_hand_flame` / `maliang_vfx_phoenix_flame_body` | Single-pass premultiplied 3D turbulent tongues + fire/smoke/ember plumes |
| Vortices / Arcs / Ink | `maliang_vfx_vortex_{taiji,cyclone}_batch` / `maliang_vfx_lightning_{body,hand}` / `maliang_vfx_ink_wash` | Log-spiral vortices, strike-and-prune lightning, sumi-e ink clouds |
| Map (CK3 / Vic3 / EU5) | `maliang_map_pbr` / `maliang_map_usercolor` / `maliang_map_terrain_snap` / `maliang_map_skinned` (plus native EU5 `maliang_eu5_mesh2_{pbr,bronze,jade}`) | Cross-engine lightweight map/skinned-unit PBR & EU5 `cw/mesh2` pipeline |

---

## 4. 24-Module Core, Split Config & 5-Domain Atom Catalog

### Module Map

| File | Stage | Public Primitives / Entrypoints |
| --- | --- | --- |
| `maliang_user_config.fxh` + `maliang_cfg_{pbr,vfx,trackb}.fxh` | Shared | 158 live `ML_CFG_*` knobs (incl. 4 linear `float3` RGB knobs, 157 `ML_OV_*` overridable + `MALIANG_API_VERSION 100`), split into PBR / VFX / Track B headers |
| `maliang_platform.fxh` | Shared | `MaliangTime`, `MaliangGetPortraitLightDir/Type`, `MaliangPackOutput`, `MaliangApplyOpacity`, `MaliangColorMaskBlend`, samplers, `ConstantBuffer(5)` |
| `maliang_states.fxh` | State | `maliang_no_cull`, `maliang_back_cull`, `maliang_shadow_rs`, `maliang_rt_opaque/alpha/additive/premul`, `maliang_alpha_to_coverage`, `maliang_depth_rw/ro` |
| `maliang_math.fxh` | Shared | `MaliangSafeNormalize`, `MaliangSafeAtan2`, `MaliangRotX/Y/Z`, `MaliangHash3`, `MaliangBeltramiCurl3D`, `MaliangCapsuleSDF`, `MaliangPortraitBodySDF`, `MaliangSoftBodyFade`, `MaliangHeadAvoidFade`, `MaliangDecodeQuad`, `MaliangBillboardBasis`, `MaliangHandFrame`, `MaliangToneGuard`, `MaliangPrismRimFast`, `MaliangBoxSDF`, `MaliangSegSDF`, `MaliangColorOverLife`, `MaliangEaseOutBack`, `MaliangSpringOsc`, `MaliangSampleCurlCloud`, `MaliangSampleVolume3D`, `MaliangSharpenA2C` |
| `maliang_atoms.fxh` | Umbrella | Acyclic 5-line umbrella including the 5 orthogonal atom modules below |
| `maliang_atom_domain.fxh` | Shared+PS | Domain/UV warp atoms: `MaliangAtomBoxFilterPulse`, `MaliangAtomBoundaryErode`, `MaliangAtomDeformBarr`, `MaliangAtomConePageCurl`, `MaliangAtomPGAScrewMotor`, `MaliangAtomConformalDroste`, `MaliangAtomFlowMapDualPhase`, `MaliangAtomHoloGlitchPrism`, `MaliangAtomSeamGridAA`, `MaliangAtomNearestUVAA`, `MaliangAtomEyeCorneaRefract`, `MaliangAtomInteriorMap`, `MaliangAtomPoincareHyperbolic`, `MaliangAtomCurlDomainWarp` |
| `maliang_atom_field.fxh` | Shared+PS | Field/SDF/Ray atoms: `MaliangAtomQuadBezierSDF`, `MaliangAtomHopfVillarceau`, `MaliangAtomGyroidCarving`, `MaliangAtomJacobianCaustics`, `MaliangAtomHexForcefield`, `MaliangAtomDashSDF`, `MaliangAtomVoronoiCrackle`, `MaliangAtomTriplanarRNM`, `MaliangAtomPhasorNoise2D`, `MaliangAtomRayPlaneDiff`, `MaliangAtomRayWaveNewton` |
| `maliang_atom_optic.fxh` | Shared+PS | Optical/BRDF/NPR atoms: `MaliangAtomHGPhase`, `MaliangAtomMetalFresnel`, `MaliangAtomShadowTerminator`, `MaliangAtomAnisoGGX`, `MaliangAtomSheenLTC`, `MaliangAtomSGGXMicroflake`, `MaliangAtomDiffractionGrating`, `MaliangAtomCauchyDispersion`, `MaliangAtomAiryThinFilmRGB`, `MaliangAtomCelTerminator`, `MaliangAtomCMYKHalftone`, `MaliangAtomFiberChiang`, `MaliangAtomWeingartenTensor`, `MaliangAtomConvexGemTrace` |
| `maliang_atom_slab.fxh` | PS | Layered slab & medium atoms: `SMaliangSlab`, `MaliangSlabBase/Mix/Layer`, `MaliangAtomCoatDarkening`, `MaliangAtomWetness`, `MaliangAtomTopCoatAccum`, `MaliangAtomBurleySSS`, `MaliangSlabDualSpecular`, `MaliangSlabThinWalled`, `MaliangAtomGuofengInkSlab`, `MaliangAtomLiquidVessel`, `MaliangAtomGoursatCrystal` |
| `maliang_atom_radiance.fxh` | Shared+PS | Radiance/Area-Light/CAS/Volumetric atoms: `MaliangAtomCoronaGlow`, `MaliangAtomCosinePalette`, `MaliangAtomOpticalFlare`, `MaliangAtomAreaLightMRP`, `MaliangAtomBodyAnalyticAOShadow`, `MaliangAtomFfxCAS5`, `MaliangAtomPeakGlow`, `MaliangAtomPocketUniverse` |
| `maliang_skinning.fxh` | VS | `MaliangLoadJointCols`, `MaliangSkinExactLBS` (cofactor normal + Frobenius volume push + DQS), `MaliangSkinPosOnly` |
| `maliang_dynamics.fxh` | VS | `MaliangRodriguesRMF`, `MaliangInwardRectify`, `MaliangApplyClothWaveTBN`, `MaliangApplyMicroMotion` (Barr/PageCurl/PGA/Scroll/Shatter/VAT), `MaliangCometEmitterWithVel`, `VS_maliang_standard/shadow/mesh_anim/ribbon/tao_knot/mir_surface` |
| `maliang_lighting.fxh` | PS | `MaliangSampleAiryDielectric/Bronze`, `MaliangSampleBrdfLut`, `MaliangSampleJadeBeer`, `MaliangSampleBlackbody`, `MaliangSampleSilkTint/JadeRim/Prism`, `MaliangComputeMicroGeoAndSpecAA`, `MaliangEvalClearcoat`, `MaliangEvalUnifiedIBL`, `MaliangEvalDirectLights` (terminator softening + AnisoGGX + MRP area lights) |
| `maliang_materials.fxh` | PS | `MaliangHexTileWeights`, `MaliangEvalPOM`, `MaliangApplySilkBrocade` (LTC sheen + SGGX), `MaliangApplyHairFeather`, `MaliangApplyMaterialMorph`, `MaliangJadeInteriorParallax`, `PS_maliang_pbr` (zero-cost opt-in atom hooks), `PS_maliang_court_selection` |
| `maliang_physics.fxh` | Shared | `MaliangAnalyticBounceY`, `MaliangErraticDart`, `MaliangApplyShieldDeflect`, `MaliangPlexusTrajectoryEx`, `MaliangPlexusTrajectory` |
| `maliang_primitives.fxh` | PS | `MaliangEvalRaySphere`, `MaliangEvalRayCube`, `MaliangRenderPrimitive` |
| `maliang_plexus.fxh` | VS+PS | `VS/PS_maliang_plexus_{nodes,edges,facets}`, `VS/PS_maliang_aux_burst`, `VS/PS_maliang_trail` |
| `maliang_form.fxh` | VS+PS | `MaliangFormNoise3D`, `VS/PS_maliang_form`, `VS/PS_maliang_blackhole_stream`, `PS_maliang_blackhole_core` |
| `maliang_particles.fxh` | VS+PS | `VS_maliang_{billboard,orbit_quad,vortex}`, `PS_maliang_{vol_puff,sprite,comet,vortex}` |
| `maliang_vfx_special.fxh` | VS+PS | `VS/PS_maliang_{lightning,flame_tongue}`, `VS_maliang_vortex_shell`, `PS_maliang_{vfx_3d,uv_fx,veil_cloud,eye_vfx,turb_vortex,vortex_ribbon,constellation,godrays,ritual_ripple}` |
| `maliang_vanilla_core.fxh` | PS | Lightweight Track B, court & grading helpers (`MaliangCoreSafeNorm`, `MaliangCoreToneGuard`, `MaliangCoreSpecAA`, `MaliangCoreSkin/Eye/Hair/Cloth/WaterEnhance`, `MaliangCoreCourtAlbedoFloor`, `MaliangCoreCourtRelight`, `MaliangCoreCourtSSAOColor`, `MaliangCoreColorGrade`) |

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

**Recipe D — Per-Effect Local Overrides (`ML_OV_*`) & Spatial Motion Primitives (Zero Runtime Cost)**
- All 149 numeric parameters in `maliang_user_config.fxh` support compile-time per-effect overrides via `ML_CFG_* ↔ ML_OV_*`. Unspecified parameters inherit the global config; overridden ones affect ONLY that `Effect`:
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
- Generate standalone zero-comment override `.shader` files from any built-in Effect or alias with validated parameter names and automatic companion `Shadow` passes: `python tools/maliang.py new my_fx --from getcolor --set GETCOLOR_DEPTH=24.0 --set DELAY_STEP=0.24 -o gfx/FX/my_fx.shader`.
- Three ready-to-use spatial motion Effects ship out of the box: `maliang_vfx_getcolor_3d` (VS `PdxTex2DLod0` image-driven 3D solid particle relief + staggered Bezier wave), `maliang_vfx_pbr3d_bezier` (cubic-Bezier 3D spline trajectories with analytic tangent banking), and `maliang_vfx_pbr3d_slicer` (staggered slice pop + axial `Twist` deformation).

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

3. **3D Plexus Candidate Edges & Facets**
   - **Edges**: 4-vertex quad per candidate pair; `Position = A0`, `Normal = normalize(B0 - A0)`, `UV1.x = length(B0 - A0)`, `UV1.y = EdgeSeed`, `UV0.x ∈ {0, 1}` (endpoint), `UV0.y ∈ {0, 1}` (ribbon side).
   - **Facets**: 3-vertex triangle; each corner stores its own anchor in `Position`, unit vectors to the other two anchors in `Normal` and `Tangent`, distances in `UV1.xy`, and barycentric coordinates `(0,0)` / `(1,0)` / `(0,1)` in `UV0.xy`.

4. **Portrait Coordinate Space Notes & `ML_CFG_BODY_SCALE`**
   - Default SDF and hand-anchor constants assume CK3 adult portrait scale in centimeters (`FloorY = 7 cm`, torso `Y ≈ 74–136 cm`, head `(0, 156, -2)`). Bind hand/fingertip VFX to `bn_r_fi_index3`; `MaliangHandFrame` projects `(-2.50, 0.20, 0)` along the live finger tip vector with pose-adaptive `DownDrop`. For non-standard rigs (dwarves, children, giants, mythic creatures), tune `BODY_SCALE` (`ML_CFG_BODY_SCALE` / `ML_OV_BODY_SCALE`, default `1.00`) without editing `.fxh` files.
   - **DCC-Agnostic Packing Tools (Blender / Maya / 3ds Max / C4D / Direct `.mesh`)**:
     - **Blender 3.6 / 4.x**: Install `tools/maliang_blender_addon.py` (`View3D > Sidebar > MaLiang`).
     - **Autodesk Maya 2020–2025 (`PdxExporter`)**: Run `tools/maliang_maya_packer.py` in Maya Script Editor (packs `uvSet1` + locks custom normals while keeping `skinCluster` weights).
     - **Direct Paradox `.mesh` ↔ `.glb` & PBR Texture CLI (Zero DCC Required)**: Run `python tools/maliang_mesh_packer.py`:
       - Generate closed 3D volumetric cloud proxy shell: `python tools/maliang_mesh_packer.py volume -o my_cloud.mesh --shader maliang_vfx_volumetric_cloud`
       - Export with `export-glb my_unit.mesh -o my_unit.glb` and reimport with `import-glb my_unit.glb -o my_unit_out.mesh`. `--shader` supplies a fallback for missing shader names. `--override-shader` replaces existing names. UV2 uses `TEXCOORD_2`. Check that external editors preserve glTF `extras` for PDX material paths, LODs and locators.
       - Pack PBR maps into mipmapped Paradox `properties.dds` & `RRxG` `normal.dds`: `pack-tex --ao ao.png --metal metal.png --rough rough.png --normal norm.png --out-properties out_properties.dds --out-normal out_normal.dds`
       - Generate 3-pass Plexus `.mesh`/`.glb` or patch existing skinned `.mesh` in-place: `plexus -o my_web.mesh --style astral` / `cloth my_robe.mesh -o my_robe_dyn.mesh --mode 2 --shader maliang_silk_dyn`
       - Inspect any `.mesh`: `python tools/maliang_mesh_packer.py inspect my_robe.mesh`

### Bake VAT with matching shadows

```bash
python tools/maliang_vat_packer.py bake-seq "frames/flag_*.obj" -o flag.dds --out-mesh flag.mesh --out-shader fx_flag.shader --hdr16f --dual-row --fps 24
```

Keep vertex order and topology fixed. Frame one is the rest pose. Put `fx_flag.shader` in the target FX folder and bind `flag.dds` to `DiffuseMap` as linear data. Both passes inherit amplitude, rate, UV1 decoding and the dual-row layout. RGBA8 remaps signed values to [0, 1]. RGBA16F stores signed normalized displacements directly.

---

## 6. Cross-Engine Porting: CK3, Victoria 3 & EU5 (DX12 & Vulkan)

### Backend Compatibility Matrix

| Title | Graphics Backend | Track A (`maliang.shader` + 24 modules) | Track B (Live Vanilla Patcher) | Verification |
| --- | --- | --- | --- | --- |
| **Crusader Kings III** | DX11 | Native (incl. 8-Effect `maliang_map.shader` + 4 modular `.shader` files) | `B1`–`B5` (8 shaders) | FXC `/O3` 458/458 + 16/16 Map |
| **Crusader Kings III** | Vulkan (`PDX_GLSL`) | GLSL compatibility macros and offline SPIR-V checks | `B1`–`B5` (8 shaders) | DXC `-spirv` + `spirv-val` |
| **Victoria 3** | DX11 / Vulkan | `install --engine vic3 [--with-map]` (generated `maliang_platform_vic3.fxh` + 8-Effect Map) | `B1`, `B3`, `B4`, `B5` (6 shaders) | FXC `/O3` 458/458 + 16/16 Map |
| **Europa Universalis V** | **DX12 & Vulkan (DXC SPIR-V)** | `install --engine eu5 [--with-map]` (`loading_screen/gfx/FX/` + `main_menu/gfx/FX/maliang_map.shader` + `maliang_eu5_mesh2.shader`) | `B1`, `B3`, `B4`, `B5` (6 shaders across `loading_screen/` & `main_menu/`) | DXC SM 6.0 458/458 + 16/16 Map + 12/12 mesh2 |

### Europa Universalis V (DX12 & Vulkan) — 1-Command Setup

Run:
```bash
python tools/maliang.py install --mod "path/to/eu5_mod" --engine eu5
# Optional Track B vanilla portrait / water / chromatic bloom live patches:
python tools/maliang.py patches install --engine eu5 --modules B1,B3,B4 --mod "path/to/eu5_mod"
```

What `install --engine eu5` handles automatically (if installing manually, replicate these steps):
1. Installs Track A (`maliang.shader`, both LUTs, and `maliang/*.fxh`) into `<mod>/loading_screen/gfx/FX/` so every lifecycle VFS stage (`loading_screen/`, `main_menu/`, `in_game/`) can resolve `maliang/*.fxh`; passing `--with-map` also installs `docs/maliang_map_eu5.shader` into `<mod>/main_menu/gfx/FX/maliang_map.shader`.
2. Replaces `maliang/maliang_platform.fxh` with `docs/maliang_platform_eu5.fxh`, aligning all 5 verified EU5 engine differences:
   - Includes `"standardfuncsgfx.fxh"` and reads `_GCGlobalTime` in `MaliangTime()` (removes CK3-only `portrait_coa.fxh` & `shader_utility.fxh`).
   - Matches EU5 `ConstantBuffer(5)` (`LightDirT`, `PatternColorOverrides[16]`, `vCoaOffsetAndScale`) and `VS_OUTPUT_PDXMESHPORTRAIT` (`InstanceIndex : TEXCOORD7`, no `ShadowProj`).
   - Binds `MaliangNoiseLUT` / `MaliangOpticsLUT` uniformly at `Index = 14 / 15` across CK3 / Vic3 / EU5 via single-source `tools/build_platforms.py` (strictly inside Vulkan's 16-sampler per-stage baseline).
   - `maliang_materials.fxh` automatically switches to EU5's 4-argument `ApplyVariationPatterns` and `Overlay(Diffuse.rgb, CoaCol.rgb)` when `MALIANG_ENGINE_EU5` is active.
3. Patches `maliang_shadow_rs` `DepthBias` from `40000` to `500` in the copied `maliang_states.fxh` (EU5 warns values above `10000` cause shadows to fall through meshes).

> **Offline verification** covers the Track A stages in the table. Track B is compared with vanilla. CK3 GUI requires an engine-provided sprite count and Vic3/EU5 teeth need the matching vertex entry. DXC SPIR-V checks do not exercise the native game preprocessor, drivers or in-game rendering.
>
> EU5 Track B `B3` (`main_menu/gfx/FX/pdxwater.shader` & `river_surface.shader`) injects `MaliangCoreWaterEnhance` right after `CalcWater`/`CalcRiverAdvanced` and **before** `ApplyIce`/`ApplySnow`/`FlatMapBlend` so 3D liquid water gains optical depth while ice, snow, and flatmap stay crisp. EU5 next-gen map units use bindless `cw/mesh2/pdx_mesh2.fxh` (hence no `B2` patch).

### Victoria 3 — 1-Command Setup

```bash
python tools/maliang.py install --mod "path/to/vic3_mod" --engine vic3
# Optional Track B vanilla portrait / water / chromatic bloom live patches:
python tools/maliang.py patches install --engine vic3 --modules B1,B3,B4 --mod "path/to/vic3_mod"
```

Manual equivalent: copy Track A to `<mod>/gfx/FX/` and replace `maliang/maliang_platform.fxh` with `docs/maliang_platform_vic3.fxh` (generated by `tools/build_platforms.py` with `"sharedconstants.fxh"`, `GlobalTime`, `LightDirT`, `PatternColorOverrides[16]`, and unified `Index = 14 / 15`); for custom map models, also copy `docs/maliang_map_vic3.shader` to `<mod>/gfx/FX/maliang_map.shader` (or pass `--with-map`).

---

## 7. Troubleshooting

- **Edits don't appear in-game**: Verify you edited `maliang_user_config.fxh` inside the active mod folder (`gfx/FX/maliang/` for CK3/Vic3, `loading_screen/gfx/FX/maliang/` for EU5) and executed `reloadfx all`.
- **Shader compile failure after manual edit**: Run `python tools/maliang.py audit` to catch stray `//`, `/* */`, or `#` comment lines, invalid Effect entrypoints, or typoed `ML_OV_*` overrides.
- **White collars/beards glowing too brightly**: Run `python tools/maliang.py config --set BLOOM_CHROMA_GATE=0.88 --set BLOOM_THRESHOLD=0.78` and execute `reloadfx all`.
- **CK3 Royal Court too dark or bright**: Tune `COURT_AMBIENT_LIFT` (default `1.00`, `0.0` = pure vanilla ambient, `1.3–1.6` = brighter dark halls) via `python tools/maliang.py config --set COURT_AMBIENT_LIFT=1.35` and run `reloadfx all`.
- **Steam installation not auto-detected**: Pass `--game-dir "path/to/Game Root"` (the folder containing `game/` and `jomini/`) to `python tools/maliang.py patches install`.
- **Mod conflict or new Paradox DLC patch**: Re-run `python tools/maliang.py patches install --engine <ck3|vic3|eu5> ...` to regenerate fresh Track B patches against the updated vanilla game files, or run `patches remove` (or disable the separate B1–B3 submod) while keeping 100% of Track A active.
