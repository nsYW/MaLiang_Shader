<p align="center">
  <img src="docs/thumbnail.png" width="256" height="256" alt="马良着色器 · MaLiang Shader" />
</p>

<h1 align="center">马良着色器 · MaLiang Shader v1.0</h1>

<p align="center">
  <strong>面向 Paradox Clausewitz / Jomini 引擎的模块化次时代 PBR、解析动力学与无状态 GPU 特效着色器套件</strong><br/>
  王国风云 3 (DX11 / Vulkan) · 维多利亚 3 (DX11 / Vulkan) · 欧陆风云 5 (DX12 / Vulkan)
</p>

<p align="center">
  <a href="README.md">English</a> ·
  <a href="docs/MANUAL_CN.md">完整操作与开发者手册 (中文)</a> ·
  <a href="docs/MANUAL_EN.md">Developer Manual (EN)</a> ·
  <a href="presets/README.md">纯代码预设库与 CLI</a>
</p>

---

## 引擎实机效果展示

<table>
  <tr>
    <td align="center" width="33%">
      <img src="docs/showcase_plexus_silk.png" width="100%" alt="AE Plexus 3D 星网、触地 Aux 爆星火花与丝绸玉佩 PBR" /><br/>
      <sub><b>AE Plexus 3D 星网 + 触地 Aux 火花 + 丝绸/玉佩 PBR</b><br/>实时距离连线星核、解析弹跳触地爆星、Charlie 丝绒光泽与玉佩通透质感</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/showcase_runes_bloom.png" width="100%" alt="环绕竹简、自发光篆书符文与色度门控流彩泛光" /><br/>
      <sub><b>悬浮环绕竹简 + 发光篆文 + 色度门控流彩泛光</b><br/>高饱和古字流彩晕染，同时自动抑制白领与皮肤高光过曝</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/showcase_nuwa_scales.png" width="100%" alt="神话鳞甲薄膜干涉、八卦光环涡流、神瞳与贴体 SDF 仙雾" /><br/>
      <sub><b>神话鳞甲 + 八卦涡流光环 + 神瞳 + 贴体 SDF 仙雾</b><br/>Airy 薄膜干涉蛇鳞、自发光神瞳、层叠涡流光轮与解析人体 SDF 柔化云气</sub>
    </td>
  </tr>
</table>

---

## 为什么做马良

Paradox 的肖像与挂件管线天生缺少现代游戏引擎的特效基础设施：没有 Compute Shader，没有持久化粒子缓冲，皮肤靠假自发光硬凑通透感，毛发透明裁剪满屏锯齿，大地图 `pdxmesh.shader` 单像素烧掉 **1,759 个指令槽**，普通加法泛光一开就把白领子和白胡子炸成雪盲。

**马良着色器**在标准 Vertex/Pixel Shader 约束内正面解决这些问题：拆分为 **21 个正交 `.fxh` 基元模块**（以五域原子基元库 `maliang_atom_{domain,field,optic,slab,radiance}.fxh` 与 `maliang_atoms.fxh` 总伞为底座，汇聚 **32 组去重单 Pass 原子基元**）+ **2 张预烘焙 LUT**，零外部运行时依赖、零注释（彻底避开 P 社预处理器解析坑），DX11 FXC 与 DXC SM 6.0 / Vulkan SPIR-V / `PDX_GLSL` 全链路安全，未启用基元经编译器死代码消除实现 **0 额外指令开销**。

---

## 核心革新点

### 1. 单次采样八波段光学图集（`maliang_optics_lut.dds`）
把 8 组物理光学积分离线烘焙进同一张 `256×256` RGBA16F 纹理，运行时仅需 1 次 LOD0 采样：
- **Airy 薄膜干涉**：同时覆盖神话鳞甲/羽翼的介质虹彩，与青铜氧化层的金属包浆变色。
- **五域正交原子基元库（`maliang_atom_{domain,field,optic,slab,radiance}.fxh`）**：系统吸收学术图形学（2015–2026）、三大引擎/显卡大厂（UE5/Unity/Filament/Valve/AMD FidelityFX）、影视级管线（ILM/Wētā/Houdini）、AE/AviUtl 风格化 NPR、单 Pass 黑科技与高等应用几何（Barr 1984 雅可比形变、Weingarten 曲率张量、PGA 射影几何代数螺旋运动、共形 Droste 螺旋、4D Hopf 纤维丛、庞加莱 `{7,3}` 双曲圆盘、Goursat 四次代数晶石），提炼为 **32 组正交可组合基元**，按需编译、零冗余开销：
  - **Tier S 底层常驻物理升级**：**Estevez-Kulla (Disney 2019)** 阴影明暗交界线柔化（`ML_CFG_SHADOW_TERMINATOR`）、**Heitz (2014)** 真各向异性 GGX 高光（丝绸/青铜/织锦）、**Zeltner (SIGGRAPH 2022)** LTC 纤维绒光（取代 Charlie 并直接省去 1 次 LUT 采样！）+ **Heitz (SIGGRAPH 2015)** SGGX 微纤椭球经纬纱线 BRDF、**Karis (2013)** 朝堂球面/圆盘面光源 MRP 面积高光、**Snell 角膜穹顶折射**（`ML_CFG_EYE_REFRACT`）、**OpenPBR** 涂膜全内反射物理变暗（`MaliangAtomCoatDarkening`），以及 Track B `B3` 升级至 **Stam (1996)** 解析 2×2 波面黑塞行列式 RGB 色散焦散。
  - **零开销按需开启材质与风格化 NPR**：宋代哥窑金丝铁线冰裂纹 + **Christensen-Burley (2015)** 归一化次表面散射 + 双瓣釉面（`maliang_porcelain_ge`）、曜变天目瓷 4 阶 **Fraunhofer 衍射光栅** + **Belcour (SIGGRAPH 2017)** 解析 Airy 薄膜（`maliang_yohen_tenmoku`）、**OpenPBR 薄壁背光透射**宫灯/书卷（`maliang_lantern_thin`）、**国风水墨飞白与青绿矿物薄片**（`maliang_guofeng_ink`）、动漫/ArcSys 阶跃色阶与天使环发丝（`maliang_cel_toon` / `maliang_cel_hair`）、顶向高度插值积雪/墓尘/青苔（`maliang_snow_armor` / `maliang_dust_statue`）、3D 无缝 **TPMS 螺旋曲面镂空玉雕**（`maliang_gyroid_jade`）、明清木刻版画 CMYK 网点（`maliang_woodblock_print`）、**AMD FidelityFX CAS** 5 采样自适应锐化 + 亚纹素防闪烁抗锯齿 + 零贴图 `NormalMap.r` 峰值自发光（`maliang_crisp_heraldry`）、Valve 双相流动贴图（`maliang_flow_silk`）、六边形受击波纹护盾（`maliang_hex_shield`）、全息色散故障扫描（`maliang_holo_glitch`），以及 Barr/圆锥翻页/PGA 螺旋同步阴影顶点变形器（`maliang_barr_banner` / `maliang_page_curl` / `maliang_pga_relic`）。
  - **单 Pass 黑科技与高等几何特效**：Alyx 级单 Pass 晃动酒液/丹瓶（`maliang_vfx_liquid_vessel`，269 槽）、蜘蛛侠式单面片 3D 宫殿内景映射（`maliang_vfx_interior_room`，212 槽）、凸十二面体双反弹全内反射宝石火彩（`maliang_vfx_gem_fire`，314 槽）、8 切片蓝噪波 Kali 分形袖珍宇宙宝珠（`maliang_vfx_pocket_universe`，141 槽）、变形宽银幕光晕与星芒镜头鬼影（`maliang_vfx_optical_flare`，142 槽）、共形 Droste 无限螺旋 + 精确二次贝塞尔篆符阵（`maliang_vfx_droste_runes`，331 槽）、4D $S^3$ Hopf 纤维丛连环光笼（`maliang_vfx_hopf_cage`，170 槽）、庞加莱 `{7,3}` 非欧双曲铜镜（`maliang_vfx_hyperbolic_mirror`，126 槽）与 Goursat 四次代数晶石光追（`maliang_vfx_goursat_crystal`，136 槽）。
- **工业光魔 (ILM MaterialX/OpenPBR) + 维塔 (Wētā FX Manuka/Loki) + Belcour (SIGGRAPH 2018) 原子薄片代数**：以闭式 Adding-Doubling 算子（`SMaliangSlab` / `MaliangSlabLayer` / `MaliangSlabMix`）统一清漆/水湿膜/釉面/水墨叠层，内置 **ILM Gulbrandsen (2014)** 金属复折射率边缘凹陷（`ML_CFG_METAL_EDGE_TINT`）、**Wētā Chiang** `R+TT+TRT` 逆光透射双散射发丝/羽绒（`ML_CFG_HAIR_TT_SCATTER`）、**Wētā 潮湿多孔变暗 + 薄水膜算子**（`maliang_wet_bronze` / `maliang_wet_silk` / `ML_CFG_WETNESS`）与双瓣 **Henyey-Greenstein** 体积相函数（`ML_CFG_VOLUME_HG_G`）。
- **EON (JCGT 2025) 能量守恒粗糙漫反射 + Deliot & Belcour (HPG 2023) $O(1)$ 双 MIP 微面闪烁 + Eric Penner 曲率皮肤 SSS**：用最新学术级 EON 漫反射替代平淡 Lambert（`ML_CFG_DIFFUSE_EON`），为织金锦缎与鎏金青铜提供远近缩放零闪烁抖动的恒定开销微面星光，并在 Track A `maliang_skin` 与 Track B `B1` 同步引入屏幕空间曲率血红蛋白散射。
- **Kulla-Conty 多重散射 + Charlie 丝绒 + Filament 各向异性 IBL 弯曲反射 + 独立清漆层 + Jimenez 多反弹彩色 AO + RNM 经纬微法线**：消除高粗糙度发灰与脏黑缝隙，让丝绸、战国漆器与拉丝青铜在环境光下呈现真实物理层次。
- **Tatarchuk 5 步浮雕视差遮蔽 POM（`maliang_relief_pom`）+ Heitz & Neyret (HPG 2018) 3 采样六边形去重复（`maliang_court_hex_pbr`）+ Kavan (TOG 2008) 双四元数蒙皮 DQS（`maliang_silk_dqs`）**：零额外贴图实现青铜/石刻浮雕深凹与 2 步软自阴影、基于 `PdxTex2DGrad` 的无接缝大面积石板/宫墙去重复，以及关节零塌陷双四元数蒙皮（均含同步 Shadow Pass）。
- **NVIDIA Neural Materials 风格 Tiny-MLP 神经织锦（`maliang_neural_brocade`）**：纯 HLSL 2 层 8 神经元神经网络 BTF（零 Tensor Core、DX11/DX12/Vulkan 全通），还原云锦/螺钿/曜变天目瓷随视角变幻的复杂多层流彩。
- **Beer-Lambert 玉石折射视差 + IGN 无网格薄纱透明（`maliang_silk_gauze`）+ 5 套整身材质变身（`maliang_statue_{gold,jade,terracotta}` / `maliang_{frost,ember}_body`）+ 炽热焦边溶解（`maliang_vfx_dissolve_{burn,jade}`）**。
- **普朗克黑体辐射色带（1,000K–12,000K）**、丝绸视角偏色、玉缘光与色散棱镜。

### 2. 精确余子式 LBS 蒙皮与 `C¹` 解析布料波纹 TBN
- 直接从 Clausewitz 压缩的 `JointVertexMatrices`（每骨骼 3 个 `float4`）精确求 3×3 余子式法线矩阵，非均匀缩放骨骼下法线零畸变。
- 通过 **Frobenius 范数塌陷比**（`‖M_lbs‖² / Σ w_i‖M_i‖²`）解析检测关节「糖纸拧紧」塌陷，并沿蒙皮法线自动外推补回体积。
- 宽袖、袍摆、缎带与垂珠完全在 VS 内用解析波驱动，同步求偏导重建 `C¹` 切空间（`∂Δ/∂s`, `∂Δ/∂u`）与 **Rodrigues 无扭转标架（RMF）**，高光随波自然游走，且同步驱动阴影 Pass（`VS_maliang_shadow`）避免影子脱节。

### 3. 无 Compute Shader 的纯解析 GPU 粒子与特效引擎
所有粒子运动、碰撞、连线与火烟均由「顶点属性 + 时间 `T`」闭式求解，零 CPU 更新开销、零读写缓冲、完全帧率无关：
- **AE Plexus 动态连线与成面（`maliang_plexus.fxh`）**：边与三角面在 `Normal`/`Tangent`+`UV1` 编码邻点位移；运行时各端点独立求同一确定性轨迹 `MaliangPlexusTrajectory()`，按实时 3D 距离动态拉伸连线、生成菲涅尔晶面或裁剪退化。
- **多段弹性碰撞 + Particular Aux 爆星 + rikky 解析残影**：分段抛物线 `MaliangAnalyticBounceY()` 闭式算出三段弹跳与精确首次触地时刻 `FirstHitT`，触发触地二次爆星（Aux）；残影（Trail）直接回溯 `T - Δt` 并叠加三色生命周期渐变，另内置 `rikky` 风格悬停突进（`MaliangErraticDart`）。
- **TNO 级单 Pass 解析光追与无摩尔纹基元（`maliang_atoms.fxh` / `maliang_primitives.fxh`）**：含**解析盒式积分石缝/雕纹零摩尔纹抗锯齿**（`maliang_court_masonry_aa`）、**4 步牛顿迭代曲面波浪光追 + 精确射线平面微分传递**（`maliang_vfx_ray_banner`，仅 221 PS 槽在单个双三角面片上实时光追飘扬 3D 旗幡）、有机边界噪波侵蚀（`4*m*(1-m)`），以及 **4× RGSS 旋转网格超采样** 3D 球体、OBB 线框立方体与锐边晶石。
- **胡渊鸣太极 / 离线物理 VAT 顶点动画回放（`maliang_vfx_vat_cloth` + `tools/maliang_vat_packer.py`）**：将离线 Taichi MPM/XPBD、Blender、Maya 或 Houdini 物理布料/破碎序列烘焙为 RGBA8/RGBA16F `.dds` VAT 纹理与 QuantTaichi 8+8 位 `UV1` 打包网格，在零 Compute Shader 的 P 社引擎中以 120 FPS 同步回放网格与阴影。
- **AE & AviUtl 纯解析动效矩阵**：Video Copilot **Saber** 解析 SDF 等离子/雷电剑光（`maliang_vfx_saber_{blade,thunder}`，仅 92 槽）、Trapcode **Tao** $(3,5)$ 环面纽结 RMF 管状光带（`maliang_vfx_tao_knot`）、Trapcode **Mir** 低多边形硬面分形地形与等高光晕（`maliang_vfx_mir_surface`，仅 107 槽）、Trapcode **Shine** 6 步极坐标径向色散丁达尔光束（`maliang_vfx_shine_rays`）、AviUtl **巻物展開** 无拉伸 3D 圆柱卷轴展开（`maliang_vfx_scroll_unroll`）、**砕け散る** 弹道爆裂与弹性重聚（`maliang_vfx_shatter` / `maliang_vfx_shatter_reassemble`）、**σ轴** 枯笔水墨描边（`maliang_ink_outline`），以及 AE **Deep Glow** 三倍频平方反比柔和肖像泛光（`B4`）。
- **Trapcode Form 与 Stardust 变形器（`maliang_form.fxh` / `maliang_physics.fxh`）**：双倍频 3D 分形粒沙丝绸场、4–12 瓣 3D 万花筒曼陀罗、椭球护体罩切面绕流，以及带多普勒红蓝移与引力透镜弧的黑洞奇点。
- **PopcornFX 级单 Pass 预乘火焰与焦烟**：采用预乘混合（`maliang_rt_premul`: `ONE / INV_SRC_ALPHA`），单次绘制同时输出底部炽烈黑体火焰（加法发光）与顶部深炭黑烟（Alpha 遮蔽），叠加双倍频无散 Beltrami 3D 旋度卷曲，像素开销仅 **181–201 槽 / 4–5 临时寄存器**。
- **解析人体 SDF 软粒子**：用程序化躯干胶囊 + 头部球体距离场对云雾、飘带做平滑淡出，环绕人物不穿模、不糊脸。

### 4. 双轨解耦架构与跨引擎实时原版补丁器
- **Track A（`gfx/FX/`，100% 零原版覆写本体）**：含 `maliang.shader`（200 套 Effect）+ **跨三游通用 `maliang_map.shader`**（6 套大地图 Fast-PBR Effect，`--with-map` 自动适配 **CK3 / Vic3 / EU5**）+ 21 个 `maliang/*.fxh` 模块与 2 张 LUT。不触碰任何原版着色器，CK3/Vic3/EU5 大版本更新零风险，与任意大型架空 Mod 零冲突。
- **Track B（`tools/maliang_patcher.py`，零副本跨引擎实时原版补丁器）**：仓库不再堆放易过时的原版 `.shader` 静态副本；通过 `python tools/maliang.py patches` 直接读取本机 Steam 游戏原版着色器（自动探测或 `--game-dir` 指定），自动去注释并以严格单点锚校验按需注入马良挂钩，同时支持 **CK3 / Vic3 / EU5** 三款游戏：
  - **CK3（`B1`–`B5`，8 个文件）**：肖像/朝堂（`B1`，含深黑布料物理反射兜底与 HDR 补光）、大地图 Fast-PBR 提帧（`B2`）、水体/河流光学与零贴图浅水阳光焦散（`B3`）、色度门控流彩泛光（`B4`）、**3D 专属整体调色 + AgX 电影高光滚落（`B5`，专治朱红/金箔过曝偏色，严格不碰 2D UI 菜单）**。
  - **Victoria 3（`B1` / `B3` / `B4` / `B5`，6 个文件）**：肖像（`B1`）、水体/河流光学与浅水焦散（`B3`）、流彩泛光（`B4`）、3D 专属 AgX 整体调色（`B5`）。
  - **Europa Universalis V（`B1` / `B3` / `B4` / `B5`，6 个文件）**：肖像含纹章（`B1` → `loading_screen/gfx/FX/`）、GBuffer 水体/河流光学与浅水焦散（`B3` → `main_menu/gfx/FX/`）、流彩泛光（`B4`）、3D 专属 AgX 整体调色（`B5` → `loading_screen/gfx/FX/`）。
  - **色度门控流彩泛光（`B4`）**：只对高饱和度自发光特效（`max - min` 达标）施放流彩光晕，自动过滤低饱和度白领、白须与高光皮肤。
  - **大地图 Fast-PBR 提帧（`B2`，仅 CK3，`ML_CFG_VANILLA_MAP_FAST_PBR = 1`）**：将 `pdxmesh.shader` 贴地建筑像素指令槽从 **1,759 压至 887**（`-49.6%`），`sincos` 从 **85 次压至 27 次**（`-68%`），保留冬雪与 PBR 质感。

### 5. 跨游平台隔离、局部覆写与零依赖 CLI 预设工作流
- 全部引擎差异（时间变量 `GuiTime` / `GlobalTime` / `_GCGlobalTime`、CB5 对齐、`LightDirT`、采样器索引、VS/PS `DiffuseMap`）集中收口在 `maliang_platform.fxh`，其余 20 个核心与原子模块不动一行即可跨 CK3 / Vic3 / EU5 复用。
- **双层参数体系（全局 `ML_CFG_*` + 单特效局部覆写 `ML_OV_*`）**：150 项活跃参数（新增 `SHADOW_TERMINATOR` / `EYE_REFRACT` / `SHARPEN_CAS` / `CRACKLE_SCALE` / `DIFFRACTION_PITCH` / `TOPCOAT_COVERAGE` / `CEL_THRESH` / `LIQUID_FILL`），可在独立 `.shader` 的 `Defines` 中针对单个特效覆写任意参数，编译期折叠、**零运行时分支开销**。
- **AviUtl 93 风格空间动效基元**：内置 `GetColor-V2R`（VS `PdxTex2DLod0` 图色驱动 3D 立体粒子浮雕）、3 次贝塞尔 3D 样条轨迹与级联延迟（`DelayMove`）、弹性过冲缓动（`MaliangEaseOutBack` / `MaliangSpringOsc`），以及 `MultiSlicer_P` 切片弹出 + 轴向 `Twist` 扭转。
- **编译器双门禁实测**：DX11 `fxc.exe /O3` 与微软 **DXC (`vs_6_0` / `ps_6_0`)** 全链路验证 Track A（200 套 Effect + 三游大地图 10/10 + DQS/VAT/卷轴/破碎/Barr/翻页/PGA VS 与 Shadow Pass）与三游实时 Track B **49 / 49 全过**（0 报错、0 警告、0 注释、150/150 参数全活）；彻底清零反向 `smoothstep`、负数 `pow(..., 2)`、`atan2(0,0)`、`rsqrt` 与分支内导数，原生适配 Vulkan SPIR-V 与 `PDX_GLSL`。
- **全 DCC 通吃零依赖工程工具链（`tools/` + `presets/` + `examples/`）**：10 套开箱即用 `ML_OV_*` 特效配方、统一 CLI（`tools/maliang.py`，含 **`compose` 17 × 28 × 31 声明式基元组合编译器**、`bench` FXC/DXC 硬件指令槽跑分器与 `check-mod` `.asset`/二进制 `.mesh` 自动化资产体检器）、跨游实时补丁器（`tools/maliang_patcher.py`）、原生 **Blender 3.6/4.x**（`tools/maliang_blender_addon.py`）与 **Autodesk Maya 2020–2025**（`tools/maliang_maya_packer.py`）一键打包工具、通用 **`.mesh` / `.glb` / `.obj`** 命令行打包器（`tools/maliang_mesh_packer.py`）、**Taichi / 离线物理 VAT 烘焙与 QuantTaichi 位打包器**（`tools/maliang_vat_packer.py`）、可复现 DDS LUT 离线烘焙器（`tools/bake_luts.py`）与模板样例（`examples/`）。

---

## DX11 硬件实测数据（`fxc.exe /O3`）

| 着色器 / Effect | PS 指令槽 | 临时寄存器 | 纹理采样 | 说明 |
| --- | ---: | ---: | ---: | --- |
| `maliang_silk`（Track A） | **1,207** | 37 | **11**（-1 采样！） | EON + Zeltner LTC 绒光 + Heitz SGGX 微纤经纬 + 各向异性 GGX + Disney 明暗柔化 |
| `maliang_jade`（Track A） | **1,022** | 36 | 14 | Beer-Lambert 玉石 + Snell 折射视差 + Belcour 抛光薄片 + Disney 明暗柔化 |
| `maliang_bronze_lacquer`（Track A） | **1,137** | 38 | 12 | ILM Gulbrandsen 金属菲涅尔 + 各向异性 GGX + Airy 氧化包浆 + 漆器薄片 |
| `maliang_court_pbr`（Track A） | **1,010** | 30 | 12 | 多光源皇家朝堂 + Karis MRP 面积高光 + 深黑布料兜底补光 |
| `maliang_porcelain_ge`（Track A） | **1,227** | 30 | 10 | 宋代哥窑 Voronoi 金丝铁线冰裂纹 + Burley SSS + Weingarten AA + 双瓣釉面 |
| `maliang_cel_toon`（Track A） | **344** | 12 | 8 | 动漫阶跃色阶 + 次表面暖红带 + 边缘光（编译器自动裁剪未用 PBR） |
| `maliang_vfx_liquid_vessel` | **269** | 10 | 1 | 单 Pass 晃动酒液/丹瓶 + 弯月面 + Jacobian 焦散 + Phasor 旋涡 |
| `maliang_vfx_interior_room` | **212** | 13 | 3 | 单面片 3D 宫殿视差内景映射 + Triplanar RNM |
| `maliang_vfx_gem_fire` | **314** | 11 | 5 | 凸十二面体双反弹 TIR 光追 + Cauchy 宝石色散火彩 |
| `maliang_vfx_pocket_universe` | **141** | 8 | 3 | 8 切片 IGN 蓝噪波 Kali 分形袖珍宇宙 + Curl 旋度星云 |
| `maliang_vfx_optical_flare` | **142** | 7 | 0 | 变形宽银幕拉丝光晕 + 衍射星芒 + RGB 镜头鬼影 |
| `maliang_vfx_hyperbolic_mirror` | **126** | 6 | 0 | 庞加莱 `{7,3}` 非欧双曲密铺铜镜（解析测地线 AA） |
| `maliang_vfx_goursat_crystal` | **136** | 8 | 1 | Goursat 四次代数曲面光追 + Beer-Lambert 晶石折射 |
| `maliang_vfx_ray_banner` | **221** | 10 | 1 | TNO 4 步牛顿迭代 3D 飘扬旗幡光追 + 精确射线平面微分（单面片） |
| `maliang_vfx_saber_blade` | **92** | 4 | 2 | `MaliangAtomCoronaGlow` 解析 SDF 等离子剑光 + 湍流电弧光晕 |
| `pdxmesh::snap_to_terrain`（原版 → **Fast-PBR**） | 1,759 → **887** | 23 → **13** | 53 → **38** | **指令槽 -49.6%，寄存器 -43%，`sincos` -68%** |
| `maliang_map_pbr`（CK3 / Vic3 / EU5） | **328** / **585** | 11 / 15 | 15 | 跨三游自定义大地图模型 PBR（EU5 DXC SM60 全过） |

---

## 快速上手

1. 一行命令为 **CK3 / Vic3 / EU5** 安装 Track A（零原版覆写本体；`--engine eu5` 会自动安装到 `<mod>/loading_screen/gfx/FX/` 并把 `DepthBias` 调整为 `500`）：
   ```bash
   python tools/maliang.py install --mod "你的Mod路径" --engine ck3
   ```
2. *（可选，支持 CK3 / Victoria 3 / EU5）* 根目录 `gfx/FX/` 已默认做到 **零原版覆写**。如需额外启用原版肖像/朝堂（`B1`）、CK3 大地图提帧（`B2`）、水体光学（`B3`）、流彩泛光（`B4`）或 **3D 专属整体色调分级（`B5`，不影响任何 2D UI 菜单）**，可直接实时生成补丁并一键套用风格预设：
   ```bash
   python tools/maliang.py patches install --engine ck3  --modules B1,B2,B3,B4,B5 --mod "你的CK3子Mod路径"
   python tools/maliang.py patches install --engine vic3 --modules B1,B3,B4,B5    --mod "你的Vic3子Mod路径"
   python tools/maliang.py patches install --engine eu5  --modules B1,B3,B4,B5    --mod "你的EU5子Mod路径"
   python tools/maliang.py grade ancient_scroll --fx-dir "你的CK3子Mod路径/gfx/FX"
   ```
3. 在 `.asset` 或 `.mesh` 材质中指定内置 Effect（如 `shader = "maliang_silk"`、`shader = "maliang_vfx_plexus_astral_nodes"`），或直接拖入 [presets/](presets/README.md) 中的现成配方。
4. 用 `tools/maliang.py` 生成单特效局部覆写 `.shader` 或修改全局参数，随后在游戏控制台输入 `reloadfx all` 实时热重载：
   ```bash
   python tools/maliang.py compose my_wet_jade_armor --domain dqs,pom --base jade,bronze --layer wet_coat,ink_outline -o gfx/FX/my_wet_jade_armor.shader
   python tools/maliang.py new my_azure_flame --from flame --set FLAME_SPEED=1.4 --set GLOBAL_GLOW=1.3 -o gfx/FX/my_azure_flame.shader
   python tools/maliang.py audit
   python tools/maliang.py bench --engine ck3
   python tools/maliang.py check-mod "你的Mod路径" --engine ck3
   ```

**Victoria 3** 与 **Europa Universalis V（DX12 / Vulkan）** 的生命周期目录结构（`loading_screen/` + `main_menu/`）与完整移植细节见 [docs/MANUAL_CN.md](docs/MANUAL_CN.md)。

---

## 开源协议

MIT License — 详见 [LICENSE](LICENSE)。欢迎在任意 Paradox Mod、大型架空项目或开源着色器库中自由复用。
