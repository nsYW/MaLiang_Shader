# 马良着色器 · MaLiang Shader v1.0 操作与开发者手册

本文档面向两类读者：
1. **玩家与美术调参者**：通过特效配方库（`presets/`）与零依赖 CLI（`tools/maliang.py`）安装、微调参数、启停 Track B 原版覆写，并在游戏内实时热重载。
2. **Mod 与技术美术开发者**：调用 24 个正交 `.fxh` 模块（含三分配置与五域原子基元库 32 组单 Pass 原子）组合新特效/新材质、按顶点属性协议构建或双向转换 `.mesh ↔ .glb`、打包 PBR 贴图并跨 CK3 / Vic3 / EU5（含 DX12 / Vulkan / EU5 `mesh2`）移植。

---

## 1. 目录结构与双轨架构

```text
gfx/FX/                                          # 核心 Track A（100% 零原版覆写，抗游戏更新）
├── maliang.shader                               # 229 套 PBR / 体积云 / 英雄角色 / 原子基元 / 程序化与几何特效 Effect
├── maliang_map.shader                           # 8 套跨引擎大地图 Fast-PBR Effect（含 maliang_map_skinned；Vic3/EU5 见 docs/）
├── maliang_noise_lut.dds                        # 256×256 A8R8G8B8 Perlin+Worley 细胞云气+无散旋度噪波图（9 Mips）
├── maliang_optics_lut.dds                       # 256×256 RGBA16F 6 波段光学 + 双 64×64 Void-and-Cluster 蓝噪波图（1 Mip / 524 KB）
└── maliang/                                     # 24 个正交零注释模块（三分配置 + 五域原子 + 核心，见第 4 节）

presets/                                         # 10 套开箱即用 ML_OV_* 配方 + 4 套极速模块化 .shader（presets/modules/）

tools/                                           # 零依赖 Python 3 工具链
├── maliang.py                                   # 统一 CLI：list / new / compose / config / install / patches / grade / audit / bench / check-mod
├── build_platforms.py                           # 单源三游平台头生成器与一致性门禁（--check）
├── maliang_patcher.py                           # 跨引擎 Track B 实时原版补丁器（CK3 / Vic3 / EU5）
├── maliang_mesh_packer.py                       # 通用 .mesh ↔ .glb（保留骨骼/权重/定位点）/ volume / pack-tex / cloth / inspect
├── maliang_vat_packer.py                        # 离线物理序列 HDR16F 双行法线 VAT (.dds) 与 8+8 位打包器
├── maliang_blender_addon.py                     # Blender 3.6/4.x 侧边栏插件（含布料/粒子/星网/体积云代理壳/时间轴 VAT 烘焙）
├── maliang_maya_packer.py                       # Autodesk Maya 2020-2025 面板（含体积云代理壳与时间轴 VAT 烘焙）
└── bake_luts.py                                 # 可复现 4096-spp 物理光学 + 蓝噪波 + Perlin-Worley DDS LUT 离线烘焙与校验器

tests/                                           # 自动化单测 + 零版权 mock_fx DXC SM60 / Vulkan SPIR-V 编译矩阵
examples/                                        # 开箱即用资产样例、EU5 mesh2 参考与三游 Mod 描述符模板
```

- **Track A（`gfx/FX/`，零原版覆写）**：只新增 `maliang*` 文件，不覆写任何原版着色器，CK3/Vic3/EU5 大版本更新安全无忧，可与任意架空/大改 Mod 叠加。
- **Track B（`tools/maliang_patcher.py`，零副本跨引擎实时原版补丁器）**：仓库不再存放易随游戏更新腐化的原版 `.shader` 静态副本；`maliang.py patches` 直接读取本机 Steam 游戏目录中的原版着色器（自动探测或 `--game-dir` 指定），剥离全部注释并以严格单点锚校验注入零注释马良挂钩：
  - **CK3（`gfx/FX/`）**：`B1`（`jomini/portrait.shader`、`court_scene.shader`）、`B2`（`pdxmesh.shader` 大地图 Fast-PBR）、`B3`（`pdxwater.shader`、`river_surface.shader`）、`B4`（`jomini/gui_portrait.shader`、`jomini/downsample.shader`）、`B5`（`jomini/restorescene.shader` —— 3D 专属整体调色，严格不碰 2D UI 菜单）。
  - **Victoria 3（`gfx/FX/`）**：`B1`（`jomini/portrait.shader`）、`B3`（`pdxwater.shader`、`river_surface.shader`）、`B4`（`jomini/gui_portrait.shader`、`jomini/downsample.shader`）、`B5`（`jomini/restorescene.shader`）。*（不含 `B2`：Vic3 原版 `pdxmesh.shader` 无 CK3 `MAP_LIGHTING_HACK` 指令槽瓶颈。）*
  - **Europa Universalis V（`loading_screen/gfx/FX/` 与 `main_menu/gfx/FX/`）**：`B1`（`loading_screen/gfx/FX/jomini/portrait.shader`，含 `PS_attachment_coa`）、`B3`（`main_menu/gfx/FX/pdxwater.shader`、`main_menu/gfx/FX/river_surface.shader`）、`B4`（`loading_screen/gfx/FX/jomini/gui_portrait.shader`、`loading_screen/gfx/FX/jomini/downsample.shader`）、`B5`（`loading_screen/gfx/FX/jomini/restorescene.shader`）。*（不含 `B2`：EU5 地图已迁移至 GBuffer + Bindless `cw/mesh2`。）*

```bash
# 查看目标 Mod 已安装的 Track B 模块（支持 ck3 / vic3 / eu5）
python tools/maliang.py patches status --engine ck3 --mod "你的Mod路径"
# 仅安装低风险 B4 流彩泛光（自动探测本机 Steam 安装路径）
python tools/maliang.py patches install --engine eu5 --modules B4 --mod "你的EU5主Mod路径"
# 将 B1-B3 安装到独立可选子 Mod 目录（游戏内排在主 Mod 之后加载，也可用 --game-dir 手动指定游戏路径）
python tools/maliang.py patches install --engine ck3  --modules B1,B2,B3 --mod "你的CK3子Mod路径"
python tools/maliang.py patches install --engine vic3 --modules B1,B3    --mod "你的Vic3子Mod路径"
python tools/maliang.py patches install --engine eu5  --modules B1,B3    --mod "你的EU5子Mod路径"
# 支持 --dry-run 演练，或一键卸载指定模块（保留 Track A 本体不受影响）
python tools/maliang.py patches remove --engine eu5 --modules B1,B3 --mod "你的EU5子Mod路径"
```

---

## 2. 使用纯代码预设库与 CLI（`tools/maliang.py`）实时调参

马良采用 **「纯代码预设库 + 零依赖 Python 3 CLI + 引擎内真实热重载」** 工作流：直接以 `gfx/FX/maliang.shader` 与 `maliang_user_config.fxh` 为单一真相源（零参数漂移），在真实引擎光照与噪波下所见即所得调参。

```bash
# 1) 浏览所有内置 Effect、简称别名、158 项活跃参数（含 RGB 旋钮）与现成预设
python tools/maliang.py list aliases
python tools/maliang.py list knobs --group FLAME
python tools/maliang.py list presets

# 2) 一键安装 Track A + 引擎桥接（ck3 / vic3 / eu5）；可用 --modules 仅装需要的模块加速编译
python tools/maliang.py install --mod "你的Mod路径" --engine ck3 --effects fx_sacred_fire_azure,fx_plexus_constellation_tight
python tools/maliang.py install --mod "你的Mod路径" --engine ck3 --modules pbr,volumetric

# 3) 查看/微调全局参数（支持 #RRGGBB 或 r,g,b 线性 RGB），或一键套用 3D 专属整体调色预设（需 B5）
python tools/maliang.py config --show --group BLOOM
python tools/maliang.py config --set FLAME_COLOR_A=#11AAFF --set BLOOM_CHROMA_GATE=0.88 --set SILK_SHEEN=1.22
python tools/maliang.py grade --list
python tools/maliang.py grade ancient_scroll

# 4) 用声明式基元组合器把 17×32×31 个原子自由拼装成零注释专用 .shader（自动带同步 Shadow Pass）
python tools/maliang.py compose --list-atoms
python tools/maliang.py compose my_wet_jade_armor --domain dqs,pom --base jade,bronze --layer wet_coat,ink_outline -o gfx/FX/my_wet_jade_armor.shader
#    或基于已有 Effect 生成局部覆写 .shader（ML_OV_* 编译期覆写，零运行时开销）
python tools/maliang.py new my_gold_silk --from silk_dyn --set SILK_SHEEN=1.35 --set SILK_GLINT=1.55 -o gfx/FX/my_gold_silk.shader

# 5) 一键全量审计、FXC/DXC 硬件指令槽跑分与目标 Mod `.asset`/`.mesh` 体检
python tools/maliang.py audit
python tools/maliang.py bench --engine ck3 --stage ps
python tools/maliang.py check-mod "你的Mod路径" --engine ck3
```

修改配置或新增预设 `.shader` 后，在开启 `-debug_mode` 的游戏中按 `~` 打开控制台输入：
```text
reloadfx all
```
2–4 秒内所有材质、噪波、光照与特效即刻刷新，无需重启游戏。全部现成单特效配方清单见 [presets/README.md](../presets/README.md)。

> **重要规范**：所有 `.shader` 与 `.fxh` 文件必须保持 **零注释**（不能出现 `//`、`/* */` 或 `#` 注释行），避免 Clausewitz 宏展开与部分驱动解析异常。`maliang.py` 生成的文件自动满足零注释规范，也可用 `maliang.py audit` 随时校验。

---

## 3. 在 `.asset` / `.mesh` 中调用常用 Effect

在 `.mesh` 材质块或 `.asset` 覆写中将 `shader` 字段设为对应 Effect 名即可：

| 类别 | 常用 Effect 名称 | 用途说明 |
| --- | --- | --- |
| 服饰与材质 | `maliang_silk` / `maliang_silk_dyn` | 丝绸锦绣 PBR（`_dyn` 启用解析宽袖/袍摆微风波纹与阴影同步） |
| 服装变体 / 纹章 | `maliang_silk_varied` / `maliang_silk_coa` / `maliang_silk_coa_varied` | 完整兼容原版图案变体与纹章投影（保留 `UV2`） |
| 玉石 / 青铜 / 鳞甲 | `maliang_jade` / `maliang_bronze_lacquer` / `maliang_mythic_scale` | 各自提供 `_dyn` 与 `Shadow` 变体 |
| 人物本体与材质 | `maliang_skin` / `maliang_skin_face` / `maliang_eye` / `maliang_hair` / `maliang_hair_opaque` / `maliang_velvet` / `maliang_feather_irid` / `maliang_teeth` | Penner 预积分皮肤 SSS、双表面 Snell 角膜折射眼、Marschner 方位角发丝、丝绒、结构色虹彩羽翼与釉质牙齿 |
| 3D 体积云雾 | `maliang_vfx_volumetric_cloud` / `maliang_vfx_volumetric_cloud_gold` / `maliang_vfx_volumetric_cloud_ziqi` / `maliang_vfx_volumetric_cloud_ink` | 蓝噪波空域跳过 3D 体积步进 + 3 步太阳自阴影 + 骨骼跟随（配合 `volume` 代理壳） |
| 皇家朝堂 & 高级 PBR | `maliang_court_pbr` / `maliang_court_hex_pbr` / `maliang_relief_pom` / `maliang_silk_dqs` / `maliang_ink_outline` | 朝堂器物 PBR、六边形去重复、5 步浮雕 POM、双四元数 DQS 蒙皮、枯笔水墨描边 |
| 风格化 & 几何特效 | `maliang_vfx_saber_{blade,thunder}` / `maliang_vfx_tao_knot` / `maliang_vfx_mir_surface` / `maliang_vfx_shine_rays` / `maliang_vfx_scroll_unroll` / `maliang_vfx_shatter` / `maliang_vfx_shatter_reassemble` | SDF 光剑/雷刃、环面纽结光带、低模分形地形、径向丁达尔光、卷轴展开与弹道破碎重聚 |
| 3D 粒子星网 | `maliang_vfx_plexus_{astral,head,prism,bounce}_{nodes,edges,facets}` | 节点（3D 球/立方/晶石/星核）、距离连线、菲涅尔三角面 |
| Aux 爆星 & 残影 | `maliang_vfx_aux_bounce_sparks` / `maliang_vfx_trail_bounce` / `maliang_vfx_trail_firefly` | 弹跳触地二次爆星、多段解析回溯残影 |
| 分形场 & 黑洞 | `maliang_vfx_form_silk` / `maliang_vfx_form_mandala` / `maliang_vfx_blackhole_core` / `maliang_vfx_blackhole_stream` | 分形粒沙丝绸、万花筒曼陀罗、多普勒透镜黑洞与潮汐流 |
| 单 Pass 预乘火焰 | `maliang_vfx_flame_tongue_{torch,hand,body}` + `maliang_vfx_torch_flame` / `maliang_vfx_spirit3d_hand_flame` / `maliang_vfx_phoenix_flame_body` | 单 Pass 预乘湍流 3D 火舌 + 旋度焦烟/火星（推荐叠用） |
| 漩涡 / 闪电 / 水墨 | `maliang_vfx_vortex_{taiji,cyclone}_batch` / `maliang_vfx_lightning_{body,hand}` / `maliang_vfx_ink_wash` | 对数螺线漩涡、分段生长修剪雷电、飞白青绿水墨云 |
| 大地图（三游通用） | `maliang_map_pbr` / `maliang_map_usercolor` / `maliang_map_terrain_snap` / `maliang_map_skinned`（及 EU5 原生 `maliang_eu5_mesh2_{pbr,bronze,jade}`） | 跨 CK3 / Vic3 / EU5 轻量大地图建筑/蒙皮单位 PBR 与 EU5 `cw/mesh2` 管线 |

---

## 4. 24 个正交核心、配置与五域原子模块速查与开发者组合配方

### 模块清单一览

| 文件 | 阶段 | 核心公开函数 / 入口 |
| --- | --- | --- |
| `maliang_user_config.fxh` + `maliang_cfg_{pbr,vfx,trackb}.fxh` | 共用 | 158 项活跃 `ML_CFG_*` 参数（含 4 项线性 `float3` RGB 旋钮、157 项支持 `ML_OV_*` + `MALIANG_API_VERSION 100`）、按 PBR / VFX / Track B 三分隔离 |
| `maliang_platform.fxh` | 共用 | `MaliangTime`、`MaliangGetPortraitLightDir/Type`、`MaliangPackOutput`、`MaliangApplyOpacity`、`MaliangColorMaskBlend`、全部 `TextureSampler` 与 `ConstantBuffer(5)` |
| `maliang_states.fxh` | 状态 | `maliang_no_cull`、`maliang_back_cull`、`maliang_shadow_rs`、`maliang_rt_opaque/alpha/additive/premul`、`maliang_alpha_to_coverage`、`maliang_depth_rw/ro` |
| `maliang_math.fxh` | 共用 | `MaliangSafeNormalize`、`MaliangSafeAtan2`、`MaliangRotX/Y/Z`、`MaliangHash3`、`MaliangBeltramiCurl3D`、`MaliangCapsuleSDF`、`MaliangPortraitBodySDF`、`MaliangSoftBodyFade`、`MaliangHeadAvoidFade`、`MaliangDecodeQuad`、`MaliangBillboardBasis`、`MaliangHandFrame`、`MaliangToneGuard`、`MaliangPrismRimFast`、`MaliangBoxSDF`、`MaliangSegSDF`、`MaliangColorOverLife`、`MaliangEaseOutBack`、`MaliangSpringOsc`、`MaliangSampleCurlCloud`、`MaliangSampleVolume3D`、`MaliangSharpenA2C` |
| `maliang_atoms.fxh` | 总伞 | 统一引入下方 5 个五域正交原子模块，保持全库零循环依赖 |
| `maliang_atom_domain.fxh` | 共用+PS | 空间/UV 变形原子：`MaliangAtomBoxFilterPulse`、`MaliangAtomBoundaryErode`、`MaliangAtomDeformBarr`、`MaliangAtomConePageCurl`、`MaliangAtomPGAScrewMotor`、`MaliangAtomConformalDroste`、`MaliangAtomFlowMapDualPhase`、`MaliangAtomHoloGlitchPrism`、`MaliangAtomSeamGridAA`、`MaliangAtomNearestUVAA`、`MaliangAtomEyeCorneaRefract`、`MaliangAtomInteriorMap`、`MaliangAtomPoincareHyperbolic`、`MaliangAtomCurlDomainWarp` |
| `maliang_atom_field.fxh` | 共用+PS | 场/SDF/光追原子：`MaliangAtomQuadBezierSDF`、`MaliangAtomHopfVillarceau`、`MaliangAtomGyroidCarving`、`MaliangAtomJacobianCaustics`、`MaliangAtomHexForcefield`、`MaliangAtomDashSDF`、`MaliangAtomVoronoiCrackle`、`MaliangAtomTriplanarRNM`、`MaliangAtomPhasorNoise2D`、`MaliangAtomRayPlaneDiff`、`MaliangAtomRayWaveNewton` |
| `maliang_atom_optic.fxh` | 共用+PS | 表面光学/微面/NPR 原子：`MaliangAtomHGPhase`、`MaliangAtomMetalFresnel`、`MaliangAtomShadowTerminator`、`MaliangAtomAnisoGGX`、`MaliangAtomSheenLTC`、`MaliangAtomSGGXMicroflake`、`MaliangAtomDiffractionGrating`、`MaliangAtomCauchyDispersion`、`MaliangAtomAiryThinFilmRGB`、`MaliangAtomCelTerminator`、`MaliangAtomCMYKHalftone`、`MaliangAtomFiberChiang`、`MaliangAtomWeingartenTensor`、`MaliangAtomConvexGemTrace` |
| `maliang_atom_slab.fxh` | PS | 层叠薄片与介质原子：`SMaliangSlab`、`MaliangSlabBase/Mix/Layer`、`MaliangAtomCoatDarkening`、`MaliangAtomWetness`、`MaliangAtomTopCoatAccum`、`MaliangAtomBurleySSS`、`MaliangSlabDualSpecular`、`MaliangSlabThinWalled`、`MaliangAtomGuofengInkSlab`、`MaliangAtomLiquidVessel`、`MaliangAtomGoursatCrystal` |
| `maliang_atom_radiance.fxh` | 共用+PS | 辐射/面光源/锐化/体积原子：`MaliangAtomCoronaGlow`、`MaliangAtomCosinePalette`、`MaliangAtomOpticalFlare`、`MaliangAtomAreaLightMRP`、`MaliangAtomBodyAnalyticAOShadow`、`MaliangAtomFfxCAS5`、`MaliangAtomPeakGlow`、`MaliangAtomPocketUniverse` |
| `maliang_skinning.fxh` | VS | `MaliangLoadJointCols`、`MaliangSkinExactLBS`（精确余子式+Frobenius 补体积+DQS 双四元数）、`MaliangSkinPosOnly` |
| `maliang_dynamics.fxh` | VS | `MaliangRodriguesRMF`、`MaliangInwardRectify`、`MaliangApplyClothWaveTBN`、`MaliangApplyMicroMotion`（含弯曲扭转/圆锥翻页/螺旋运动/卷轴/破碎/VAT）、`MaliangCometEmitterWithVel`、`VS_maliang_standard/shadow/mesh_anim/ribbon/tao_knot/mir_surface` |
| `maliang_lighting.fxh` | PS | `MaliangSampleAiryDielectric/Bronze`、`MaliangSampleBrdfLut`、`MaliangSampleJadeBeer`、`MaliangSampleBlackbody`、`MaliangSampleSilkTint/JadeRim/Prism`、`MaliangComputeMicroGeoAndSpecAA`、`MaliangEvalClearcoat`、`MaliangEvalUnifiedIBL`、`MaliangEvalDirectLights`（含明暗交界柔化 + AnisoGGX + 代表点面积高光） |
| `maliang_materials.fxh` | PS | `MaliangHexTileWeights`、`MaliangEvalPOM`、`MaliangApplySilkBrocade`（LTC 绒光 + SGGX 经纬）、`MaliangApplyHairFeather`、`MaliangApplyMaterialMorph`、`MaliangJadeInteriorParallax`、`PS_maliang_pbr`（全套零开销按需原子挂钩）、`PS_maliang_court_selection` |
| `maliang_physics.fxh` | 共用 | `MaliangAnalyticBounceY`、`MaliangErraticDart`、`MaliangApplyShieldDeflect`、`MaliangPlexusTrajectoryEx`、`MaliangPlexusTrajectory` |
| `maliang_primitives.fxh` | PS | `MaliangEvalRaySphere`、`MaliangEvalRayCube`、`MaliangRenderPrimitive` |
| `maliang_plexus.fxh` | VS+PS | `VS/PS_maliang_plexus_{nodes,edges,facets}`、`VS/PS_maliang_aux_burst`、`VS/PS_maliang_trail` |
| `maliang_form.fxh` | VS+PS | `MaliangFormNoise3D`、`VS/PS_maliang_form`、`VS/PS_maliang_blackhole_stream`、`PS_maliang_blackhole_core` |
| `maliang_particles.fxh` | VS+PS | `VS_maliang_{billboard,orbit_quad,vortex}`、`PS_maliang_{vol_puff,sprite,comet,vortex}` |
| `maliang_vfx_special.fxh` | VS+PS | `VS/PS_maliang_{lightning,flame_tongue}`、`VS_maliang_vortex_shell`、`PS_maliang_{vfx_3d,uv_fx,veil_cloud,eye_vfx,turb_vortex,vortex_ribbon,constellation,godrays,ritual_ripple}` |
| `maliang_vanilla_core.fxh` | PS | 供 Track B、朝堂与调色轻量调用的 `MaliangCoreSafeNorm`、`MaliangCoreToneGuard`、`MaliangCoreSpecAA`、`MaliangCoreSkin/Eye/Hair/Cloth/WaterEnhance`、`MaliangCoreCourtAlbedoFloor`、`MaliangCoreCourtRelight`、`MaliangCoreCourtSSAOColor`、`MaliangCoreColorGrade` |

### 开发者基元组合配方（直接复用现有基元写新特效）

**配方 A：5 行写出带 3D 湍流置换与黑体着色的自定义能量焰**
```hlsl
float T = MaliangTime() * ML_CFG_GLOBAL_SPEED;
float3 Curl = MaliangBeltramiCurl3D( Input.Position.xyz * 0.6f, T * 1.4f );
float3 Displaced = Input.Position.xyz + Curl * ( 4.0f * ML_CFG_GLOBAL_TURBULENCE );
float2 VolN = MaliangSampleVolume3D( MaliangNoiseLUT, float3( Input.UV0 * 2.0f - float2( 0.0f, T ), T * 0.8f ), 0.25f );
float3 ThermalRGB = MaliangSampleBlackbody( lerp( 1200.0f, 4200.0f, VolN.x ) );
```

**配方 B：给任意自定义粒子加上护体球罩绕流 + 3D 光追球/立方体外观**
```hlsl
float ShieldGraze;
float3 Pos = MaliangApplyShieldDeflect( RawLocalPos, 0.0f, ShieldGraze );
float ShapeA;
float3 ShapeRGB;
MaliangRenderPrimitive( ML_CFG_PRIMITIVE_MODE, CornerXY, Input.UV0, BaseCol, Hash3, T, ShieldGraze, DiffuseMap, ShapeA, ShapeRGB );
```

**配方 C：用预乘混合 (`BlendState = "maliang_rt_premul"`) 在单 Pass 中同时画火焰与黑烟**
```hlsl
float3 PremulRGB = EmissiveFlameRGB * FireMask + DarkSmokeRGB * SmokeAlpha;
float OutAlpha = saturate( SmokeAlpha + FireMask * 0.25f );
return MaliangPackOutput( float4( PremulRGB, OutAlpha ), float4( 1.0f, 1.0f, 1.0f, saturate( max( OutAlpha, FireMask ) * 8.0f ) ) );
```
原理：在 `ONE / INV_SRC_ALPHA` 混合下，`OutAlpha → 0` 时退化为纯加法发光（火焰），`OutAlpha > 0` 且 `PremulRGB` 偏暗时退化为标准遮蔽 Alpha 混合（炭黑浓烟）。

**配方 D：单特效局部参数覆写 (`ML_OV_*`) 与空间动效基元组合（零运行时开销）**
- `maliang_user_config.fxh` 中全部 149 项数值参数均按 `ML_CFG_* ↔ ML_OV_*` 规则支持单特效编译期覆写。未声明时继承全局，声明后仅影响当前 `Effect`：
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
- 也可直接用命令行一键生成零注释的局部覆写 `.shader`（自动校验参数名与类型，并同步带出基础 `Defines` 与可选 `Shadow` Pass）：`python tools/maliang.py new my_fx --from getcolor --set GETCOLOR_DEPTH=24.0 --set DELAY_STEP=0.24 -o gfx/FX/my_fx.shader`。
- 内置 3 个开箱即用空间动效 Effect：`maliang_vfx_getcolor_3d`（VS `PdxTex2DLod0` 图色采样驱动 3D 实体粒子浮雕与聚散）、`maliang_vfx_pbr3d_bezier`（3 次贝塞尔缓动 + 3D 空间贝塞尔巡航轨迹）、`maliang_vfx_pbr3d_slicer`（级联切片弹出 + 轴向 `Twist` 扭转）。

---

## 5. 自定义网格顶点属性打包协议

如果你想在 Blender / Python 中为马良制作新网格，遵循以下编码约定即可直接驱动对应着色器：

1. **解析布料动力学（`MALIANG_CLOTH_DYN` + `MALIANG_UV1_EMBED`）**
   - `UV1.x = floor(ModeId) + ArcS * 0.98`：
     - `ModeId = 0`：胸口微呼吸（无需额外绑定）
     - `ModeId = 1`：宽袖（波速较快、`Ls = 44cm`）
     - `ModeId = 2`：长袍下摆（优雅缓波、`Ls = 72cm`）
     - `ModeId = 3`：大披风/飘带（大振幅、`Ls = 78cm`）
     - `ModeId = 4`：冕旒垂珠微摆（`Lstr = 14cm`）
     - `ModeId = 5`：玉佩/挂穗重力垂向 Rodrigues 摆动
   - `UV1.y = PhaseSeed ∈ [0, 1]`（同一串珠或同片布料用同一随机种子）。
   - 为避免 P 社网格导出器合并重合 `UV1` 导致顶点被焊接，开启 `MALIANG_UV1_EMBED` 时在导出端叠加 `(UV0 - 0.5) * 0.02`，着色器用 `MaliangRecoverUV1` 自动还原。

2. **GPU Billboard 粒子四边形（`MaliangDecodeQuad`）**
   - 每个粒子是一个退化微四边形（半径 `0.08 cm`），4 个顶点的 `Normal.xy = Corner / sqrt(2)`（`Corner ∈ {(±1, ±1)}`）。
   - `UV1 = BaseUV1 + Corner * 0.0004`（防顶点合并）：`BaseUV1.x` 存相位或 `floor(Layer/Orbit/ChildIdx) + Phase * 0.98`，`BaseUV1.y` 存粒子半尺寸（cm）。

3. **3D 粒子星网动态连线与成面（`VS_maliang_plexus_edges` / `facets`）**
   - **连线（Edges）**：每条候选邻边是一个 4 顶点四边形，`Position` 存端点 `A0`，`Normal` 存单位方向 `normalize(B0 - A0)`，`UV1.x = length(B0 - A0)`，`UV1.y = EdgeSeed`，`UV0.x ∈ {0, 1}` 区分端点，`UV0.y ∈ {0, 1}` 区分丝带两侧。
   - **三角面（Facets）**：每个候选三角形的 3 个顶点各自把自身锚点放 `Position`，另外两个顶点的相对方向分别放 `Normal` / `Tangent`，相对距离分别放 `UV1.x` / `UV1.y`，重心坐标放 `UV0.xy`（`(0,0)` / `(1,0)` / `(0,1)`）。

4. **CK3 肖像坐标系与 `ML_CFG_BODY_SCALE` 体型缩放（非人形模型必读）**
   - CK3 成年人形肖像单位为厘米（cm），地面碰撞默认 `FloorY = 7 cm`，躯干中心约 `Y ≈ 105–126 cm`，头部中心约 `(0, 156, -2)`；手部/指尖特效推荐绑在远节指尖骨骼 `bn_r_fi_index3`。
   - 若用于矮人、幼童、巨人或神话/非人形骨骼，无需修改 `.fxh` 源码，直接通过 `BODY_SCALE`（`ML_CFG_BODY_SCALE` / `ML_OV_BODY_SCALE`，默认 `1.00`）即可同步缩放全部躯干/头部 SDF、护体球罩与地面高度。
   - **全 DCC 通吃一键打包工具（Blender / Maya / 3ds Max / C4D / 免 DCC 直改 `.mesh`）**：
     - **Blender 3.6 / 4.x**：安装 `tools/maliang_blender_addon.py`（右侧 `MaLiang` 面板）。
     - **Autodesk Maya 2020–2025（适配 P 社官方 `PdxExporter`）**：在 Script Editor 运行 `tools/maliang_maya_packer.py`（自动写 `uvSet1` 并锁定自定义法线，保留 `skinCluster` 蒙皮权重）。
       - **直接原地改 P 社 `.mesh`、双向 `.mesh ↔ .glb` 或打包 PBR 贴图（无需装任何 3D 软件）**：运行 `python tools/maliang_mesh_packer.py`：
         - 生成 3D 体积云封闭椭球代理壳：`python tools/maliang_mesh_packer.py volume -o my_cloud.mesh --shader maliang_vfx_volumetric_cloud`
         - 用 `export-glb my_unit.mesh -o my_unit.glb` 导出模型，用 `import-glb my_unit.glb -o my_unit_out.mesh` 读回。`--shader` 仅为缺失的材质着色器提供默认值，`--override-shader` 覆盖已有值。UV2 使用 `TEXCOORD_2`，PDX 材质路径、LOD 和定位点等信息依赖 glTF `extras`，经过其他编辑器后请核对。
         - 零依赖打包 Paradox `properties.dds` 与 `RRxG` `normal.dds`：`pack-tex --ao ao.png --metal metal.png --rough rough.png --normal norm.png --out-properties out_properties.dds --out-normal out_normal.dds`
         - 生成 3 通道 Plexus `.mesh` 或原地注入蒙皮布料 `UV1_EMBED`：`plexus -o my_web.mesh --style astral` / `cloth my_robe.mesh -o my_robe_dyn.mesh --mode 2 --shader maliang_silk_dyn`
         - 一键查看任意 `.mesh` 结构：`python tools/maliang_mesh_packer.py inspect my_robe.mesh`

### 烘焙 VAT 和配套阴影

```bash
python tools/maliang_vat_packer.py bake-seq "frames/flag_*.obj" -o flag.dds --out-mesh flag.mesh --out-shader fx_flag.shader --hdr16f --dual-row --fps 24
```

所有帧要保持顶点顺序和拓扑一致，首帧为静止姿态。把 `fx_flag.shader` 放入目标游戏的 FX 目录，并将 `flag.dds` 绑定到 `DiffuseMap`，按线性数据读取。生成的主效果和阴影会同步位移幅度、播放速度、UV1 解码及双行法线格式。RGBA8 使用有符号重映射，RGBA16F 直接存归一化的有符号位移。

---

## 6. 跨游戏移植指南：CK3 / Victoria 3 / EU5（含 DX12 与 Vulkan）

### 后端兼容性矩阵（实测）

| 游戏 | 渲染后端 | Track A (`maliang.shader` + 24 模块) | Track B 实时原版补丁 | 验证状态 |
| --- | --- | --- | --- | --- |
| **Crusader Kings III** | DX11 | 原生支持（含 8 套 `maliang_map.shader` 与 4 套模块化 `.shader`） | `B1`–`B5`（8 个文件） | FXC `/O3` 458/458 + 16/16 Map |
| **Crusader Kings III** | Vulkan (`PDX_GLSL`) | GLSL 兼容宏与 SPIR-V 离线校验 | `B1`–`B5`（8 个文件） | DXC `-spirv` + `spirv-val` |
| **Victoria 3** | DX11 / Vulkan | `install --engine vic3 [--with-map]`（单源生成 `maliang_platform_vic3.fxh` + 8 套 Map） | `B1` / `B3` / `B4` / `B5`（6 个文件） | FXC `/O3` 458/458 + 16/16 Map |
| **Europa Universalis V** | **DX12 & Vulkan (DXC SPIR-V)** | `install --engine eu5 [--with-map]`（自动装入 `loading_screen/gfx/FX/` + `main_menu/gfx/FX/maliang_map.shader` + `maliang_eu5_mesh2.shader`） | `B1` / `B3` / `B4` / `B5`（6 个文件，自动分放 `loading_screen/` 与 `main_menu/`） | DXC SM 6.0 458/458 + 16/16 Map + 12/12 mesh2 |

### EU5（DX12 与 Vulkan）一行命令接入

```bash
python tools/maliang.py install --mod "你的EU5 Mod" --engine eu5
# 可选：实时生成 EU5 Track B 原版肖像 / 水体 / 流彩泛光补丁
python tools/maliang.py patches install --engine eu5 --modules B1,B3,B4 --mod "你的EU5 Mod"
```

`install --engine eu5` 自动完成以下 3 步（手动安装请对照执行）：
1. 将 Track A 文件（`maliang.shader`、两张 LUT、`maliang/*.fxh`）安装至 `<mod>/loading_screen/gfx/FX/`，确保 EU5 全部生命周期根目录（`loading_screen/`、`main_menu/`、`in_game/`）均可解析 `maliang/*.fxh`；若附加 `--with-map`，自动将 `docs/maliang_map_eu5.shader` 装至 `<mod>/main_menu/gfx/FX/maliang_map.shader`。
2. 用 `docs/maliang_platform_eu5.fxh` 替换 `maliang/maliang_platform.fxh`，自动对齐实测的 5 项 EU5 引擎差异：
   - 引入 `"standardfuncsgfx.fxh"` 并用 `_GCGlobalTime` 驱动 `MaliangTime()`（不再包含 CK3 独有的 `portrait_coa.fxh` / `shader_utility.fxh`）。
   - `ConstantBuffer(5)` 使用 EU5 的 `LightDirT` 结构体、`PatternColorOverrides[16]` 与 `vCoaOffsetAndScale`。
   - `VS_OUTPUT_PDXMESHPORTRAIT` 移除 CK3 独有的 `ShadowProj`，`InstanceIndex` 位于 `TEXCOORD7`。
   - `MaliangNoiseLUT` / `MaliangOpticsLUT` 在三款游戏中由 `tools/build_platforms.py` 统一锁定至 `Index = 14 / 15`（严格控制在 Vulkan 16 槽基础描述符保障内）。
   - `maliang_materials.fxh` 在 `MALIANG_ENGINE_EU5` 下自动切换 4 参数 `ApplyVariationPatterns` 与 EU5 `CoatOfArms` `Overlay` 纹章混合。
3. 自动将目标 `maliang_states.fxh` 中 `maliang_shadow_rs` 的 `DepthBias` 从 `40000` 调整为 `500`（EU5 引擎明确警告 `DepthBias > 10000` 会导致阴影穿透模型）。

> **离线验证范围**
> 上表的数字统计 Track A 离线编译阶段。Track B 对比原版与补丁，CK3 GUI 需要引擎提供精灵数量，Vic3 和 EU5 的牙齿材质需要选择匹配的顶点入口。DXC 的 SPIR-V 校验无法覆盖游戏的原生预处理、驱动或实机画面。
>
> EU5 Track B 的 `B3`（`main_menu/gfx/FX/pdxwater.shader` 与 `river_surface.shader`）在 `CalcWater` / `CalcRiverAdvanced` 之后、`ApplyIce` / `ApplySnow` / `FlatMapBlend` **之前**注入 `MaliangCoreWaterEnhance`，只强化 3D 液态水体光学深度，不污染冰面、积雪与平面羊皮纸地图。EU5 大地图单位/建筑已迁移至 Bindless `cw/mesh2/pdx_mesh2.fxh`，故不提供 `B2` 补丁。

### Victoria 3 一行命令接入

```bash
python tools/maliang.py install --mod "你的Vic3 Mod" --engine vic3
# 可选：实时生成 Vic3 Track B 原版肖像 / 水体 / 流彩泛光补丁
python tools/maliang.py patches install --engine vic3 --modules B1,B3,B4 --mod "你的Vic3 Mod"
```

手动等效步骤：复制 Track A 文件到 `<mod>/gfx/FX/`，用 `docs/maliang_platform_vic3.fxh` 覆盖 `maliang/maliang_platform.fxh`（由 `tools/build_platforms.py` 单源生成，含 `"sharedconstants.fxh"`、`GlobalTime`、`LightDirT`、`PatternColorOverrides[16]` 与统一的 `Index = 14 / 15`）；如需大地图着色器，将 `docs/maliang_map_vic3.shader` 复制为 `<mod>/gfx/FX/maliang_map.shader`（或直接加 `--with-map`）。

---

## 7. 常见排查

- **修改参数后游戏内没变化**：确认保存路径为当前生效 Mod 内的 `maliang_user_config.fxh`（CK3/Vic3 为 `gfx/FX/maliang/`，EU5 为 `loading_screen/gfx/FX/maliang/`），并在游戏内执行 `reloadfx all`。
- **修改着色器报编译错误**：运行 `python tools/maliang.py audit` 检查是否误添了 `//`、`/* */` 或 `#` 注释行，以及 Effect 入口名与 `ML_OV_*` 宏名是否拼写正确。
- **人物白领子或白胡子泛光过亮**：执行 `python tools/maliang.py config --set BLOOM_CHROMA_GATE=0.88 --set BLOOM_THRESHOLD=0.78`（或在 `maliang_user_config.fxh` 中直接提高对应值）后 `reloadfx all`。
- **CK3 朝堂偏暗或偏亮**：用 `python tools/maliang.py config --set COURT_AMBIENT_LIFT=1.35`（默认 `1.00`，`0.0` 为纯原版环境光，`1.3–1.6` 适合深色中式/夜色大殿）调整并在游戏内 `reloadfx all`。
- **未自动识别 Steam 游戏路径**：给 `python tools/maliang.py patches install` 传入 `--game-dir "游戏根目录"`（含 `game/` 与 `jomini/` 子目录的路径）。
- **与其他画质 Mod 联用或游戏大版本更新冲突**：更新游戏后直接重新执行 `python tools/maliang.py patches install --engine <ck3|vic3|eu5> ...` 即可基于新版原版着色器实时重生 Track B；也可随时用 `patches remove` 卸载或取消勾选独立 B1–B3 子 Mod，核心 Track A 零冲突继续运行。
