<p align="center">
  <img src="assets/thumbnail.png" width="256" height="256" alt="马良着色器 · MaLiang Shader" />
</p>

<h1 align="center">马良着色器 · MaLiang Shader v8.0</h1>

<p align="center">
  <strong>面向 Paradox Clausewitz / Jomini 引擎的模块化次时代 PBR、解析动力学与无状态 GPU 特效着色器套件</strong><br/>
  王国风云 3 (DX11 / Vulkan) · 维多利亚 3 (DX11 / Vulkan) · 欧陆风云 5 (DX12 / Vulkan)
</p>

<p align="center">
  <a href="README.md">English</a> ·
  <a href="docs/MANUAL_CN.md">完整操作与开发者手册 (中文)</a> ·
  <a href="docs/MANUAL_EN.md">Developer Manual (EN)</a> ·
  <a href="tools/maliang_studio.html">马良工坊 (可视化调参)</a>
</p>

---

## 为什么做马良

Paradox 的肖像与挂件管线天生缺少现代游戏引擎的特效基础设施：没有 Compute Shader，没有持久化粒子缓冲，皮肤靠假自发光硬凑通透感，毛发透明裁剪满屏锯齿，大地图 `pdxmesh.shader` 单像素烧掉 **1,759 个指令槽**，普通加法泛光一开就把白领子和白胡子炸成雪盲。

**马良着色器**在标准 Vertex/Pixel Shader 约束内正面解决这些问题：拆分为 **15 个正交 `.fxh` 基元模块** + **2 张预烘焙 LUT**，零外部运行时依赖、零注释（彻底避开 P 社预处理器解析坑），DX11 FXC 与 DXC SM 6.0 / Vulkan SPIR-V / `PDX_GLSL` 全链路安全。

---

## 核心革新点

### 1. 单次采样八波段光学图集（`maliang_optics_lut.dds`）
把 8 组物理光学积分离线烘焙进同一张 `256×256` RGBA16F 纹理，运行时仅需 1 次 LOD0 采样：
- **Airy 薄膜干涉**：同时覆盖神话鳞甲/羽翼的介质虹彩，与青铜氧化层的金属包浆变色。
- **Kulla-Conty 多重散射 BRDF + Charlie 丝绒织物光泽**：补回高粗糙度材质的能量损失，消除原版布料发灰发死。
- **Beer-Lambert 玉石吸收 + 双层斯涅尔折射视差**：模拟玉石内部棉絮与厚度透光，而非贴一张亮色图假装半透明。
- **普朗克黑体辐射色带（1,000K–12,000K）**、丝绸视角偏色、玉缘光与色散棱镜。

### 2. 精确余子式 LBS 蒙皮与 `C¹` 解析布料波纹 TBN
- 直接从 Clausewitz 压缩的 `JointVertexMatrices`（每骨骼 3 个 `float4`）精确求 3×3 余子式法线矩阵，非均匀缩放骨骼下法线零畸变。
- 通过 **Frobenius 范数塌陷比**（`‖M_lbs‖² / Σ w_i‖M_i‖²`）解析检测关节「糖纸拧紧」塌陷，并沿蒙皮法线自动外推补回体积。
- 宽袖、袍摆、缎带与垂珠完全在 VS 内用解析波驱动，同步求偏导重建 `C¹` 切空间（`∂Δ/∂s`, `∂Δ/∂u`）与 **Rodrigues 无扭转标架（RMF）**，高光随波自然游走，且同步驱动阴影 Pass（`VS_maliang_shadow`）避免影子脱节。

### 3. 无 Compute Shader 的纯解析 GPU 粒子与特效引擎
所有粒子运动、碰撞、连线与火烟均由「顶点属性 + 时间 `T`」闭式求解，零 CPU 更新开销、零读写缓冲、完全帧率无关：
- **AE Plexus 动态连线与成面（`maliang_plexus.fxh`）**：边与三角面在 `Normal`/`Tangent`+`UV1` 编码邻点位移；运行时各端点独立求同一确定性轨迹 `MaliangPlexusTrajectory()`，按实时 3D 距离动态拉伸连线、生成菲涅尔晶面或裁剪退化。
- **多段弹性碰撞 + Particular Aux 爆星 + rikky 解析残影**：分段抛物线 `MaliangAnalyticBounceY()` 闭式算出三段弹跳与精确首次触地时刻 `FirstHitT`，触发触地二次爆星（Aux）；残影（Trail）直接回溯 `T - Δt` 并叠加三色生命周期渐变，另内置 `rikky` 风格悬停突进（`MaliangErraticDart`）。
- **单面片解析光线追踪 3D 几何粒子（`maliang_primitives.fxh`）**：在单个 Billboard 四边形上解析求交 3D 受光球体、旋转 OBB 线框立方体与六棱晶石，彻底摆脱廉价 2D 纸片贴图且不增加面数。
- **Trapcode Form 与 Stardust 变形器（`maliang_form.fxh` / `maliang_physics.fxh`）**：双倍频 3D 分形粒沙丝绸场、4–12 瓣 3D 万花筒曼陀罗、椭球护体罩切面绕流，以及带多普勒红蓝移与引力透镜弧的黑洞奇点。
- **PopcornFX 级单 Pass 预乘火焰与焦烟**：采用预乘混合（`maliang_rt_premul`: `ONE / INV_SRC_ALPHA`），单次绘制同时输出底部炽烈黑体火焰（加法发光）与顶部深炭黑烟（Alpha 遮蔽），叠加双倍频无散 Beltrami 3D 旋度卷曲，像素开销仅 **181–201 槽 / 4–5 临时寄存器**。
- **解析人体 SDF 软粒子**：用程序化躯干胶囊 + 头部球体距离场对云雾、飘带做平滑淡出，环绕人物不穿模、不糊脸。

### 4. 双轨解耦架构与色度门控流彩泛光
- **Track A（`gfx/FX/`，100% 零原版覆写本体）**：仅含 `maliang.shader`（110 套 Effect）+ `maliang_map.shader`（6 套 CK3 大地图 Effect）+ `maliang/*.fxh` 与 2 张 LUT。不触碰任何原版着色器，CK3/Vic3/EU5 大版本更新零风险，与任意大型架空 Mod 零冲突。
- **Track B（`optional_ck3_patches/`，完全独立的 CK3 原版覆写扩展包）**：拆分为 `B1_portrait_court`、`B2_map_fast_pbr`、`B3_water_optics`、`B4_chromatic_bloom` 四个独立目录，通过 `tools/maliang_optional_patches.ps1` 按需装卸或单独打成子 Mod 避险：
  - **色度门控流彩泛光（`B4`）**：只对高饱和度自发光特效（`max - min` 达标）施放流彩光晕，自动过滤低饱和度白领、白须与高光皮肤。
  - **大地图 Fast-PBR 提帧（`B2`，`ML_CFG_VANILLA_MAP_FAST_PBR = 1`）**：将 `pdxmesh.shader` 贴地建筑像素指令槽从 **1,759 压至 887**（`-49.6%`），`sincos` 从 **85 次压至 27 次**（`-68%`），保留冬雪与 PBR 质感。

### 5. 跨游平台隔离与可视化「马良工坊」
- 全部引擎差异（时间变量 `GuiTime` / `GlobalTime` / `_GCGlobalTime`、CB5 对齐、`LightDirT`、采样器索引）集中收口在 `maliang_platform.fxh`，其余 14 个核心模块不动一行即可跨 CK3 / Vic3 / EU5 复用。
- **编译器双门禁实测**：DX11 `fxc.exe /O3` **242 / 242 全过**（0 报错、0 注释、108 项参数全活）；微软 **DXC 1.9 (`vs_6_0` / `ps_6_0`)** Track A **42 / 42 全过**；彻底清零反向 `smoothstep`、负数 `pow(..., 2)`、`atan2(0,0)` 与缺失 `rsqrt`，原生适配 Vulkan SPIR-V 与 `PDX_GLSL`。
- **`tools/maliang_studio.html`**：单文件离线双语可视化调参台，内置 11 种实时 3D Canvas 拓扑预览（含 Plexus / 弹跳爆星 / Form 丝绸万花筒 / 黑洞 / PopcornFX 圣火），支持导入导出 `.fxh` 与一键生成 CK3 / Vic3 / EU5 平台桥接文件；导出后控制台敲 `reloadfx all` 秒级热重载。

---

## DX11 硬件实测数据（`fxc.exe /O3`）

| 着色器 / Effect | PS 指令槽 | 临时寄存器 | 纹理采样 | `sincos` | 说明 |
| --- | ---: | ---: | ---: | ---: | --- |
| `maliang_silk`（Track A） | **532** | 25 | 12 | 3 | Charlie 丝绒 + 经纬双轴各向异性 + 织金闪光 + Kulla-Conty |
| `maliang_eye`（Track A） | **441** | 22 | 10 | 3 | 角膜清漆穹顶 + 虹膜焦散 + 虹膜缘暗环 |
| `maliang_hair`（Track A） | **499** | 24 | 10 | 3 | Marschner R+TRT 双高光 + Mip 锐化 A2C |
| `PS_maliang_flame_tongue` | **181–198** | 5 | 4 | 0 | 预乘双态 3D 湍流火舌 + 焦烟 |
| `PS_maliang_vol_puff`（火焰） | **201** | 4 | 3 | 0 | 旋度平流火舌 / 焦烟 / 拉伸火星 |
| `pdxmesh::snap_to_terrain`（原版） | 1,759 | 23 | 53 | 85 | CK3 原版贴地大地图建筑 |
| `pdxmesh::snap_to_terrain`（**Fast-PBR**） | **887** | **13** | **38** | **27** | **指令槽 -49.6%，寄存器 -43%，`sincos` -68%** |
| `maliang_map_pbr` | **328** | 11 | 15 | 7 | 轻量级自定义大地图模型 PBR |

---

## 快速上手

1. 将 `gfx/FX/maliang.shader`、`gfx/FX/maliang_noise_lut.dds`、`gfx/FX/maliang_optics_lut.dds` 与 `gfx/FX/maliang/` 复制到你的 Mod 的 `gfx/FX/` 目录（CK3 大地图额外复制 `maliang_map.shader`）。
2. *（可选，仅 CK3）* 根目录 `gfx/FX/` 已默认做到 **零原版覆写**。如需额外启用原版肖像/朝堂（`B1`）、大地图提帧（`B2`）、水体光学（`B3`）或流彩泛光（`B4`），可按需从 `optional_ck3_patches/` 安装到独立子 Mod：
   ```powershell
   powershell -ExecutionPolicy Bypass -File tools\maliang_optional_patches.ps1 -Action install -Modules B1,B2,B3,B4 -TargetModDir "你的CK3子Mod路径"
   ```
3. 在 `.asset` 或 `.mesh` 材质中指定对应 Effect（如 `shader = "maliang_silk"`、`shader = "maliang_jade"`、`shader = "maliang_vfx_plexus_astral_nodes"`）。
4. 浏览器双击打开 `tools/maliang_studio.html`，实时调节 **101** 项参数并导出覆盖 `gfx/FX/maliang/maliang_user_config.fxh`，游戏控制台输入 `reloadfx all` 即刻生效。

**Victoria 3** 与 **Europa Universalis V（DX12 / Vulkan）** 接入请替换 `docs/platform_templates/maliang_platform_vic3.fxh` 或 `maliang_platform_eu5.fxh`（亦可在马良工坊「跨游桥接」页一键导出），详见 [docs/MANUAL_CN.md](docs/MANUAL_CN.md)。

---

## 开源协议

MIT License — 详见 [LICENSE](LICENSE)。欢迎在任意 Paradox Mod、大型架空项目或开源着色器库中自由复用。
