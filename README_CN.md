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
      <img src="docs/showcase_plexus_silk.png" width="100%" alt="3D 粒子星网、触地 Aux 爆星火花与丝绸玉佩 PBR" /><br/>
      <sub><b>3D 粒子星网 + 触地 Aux 火花 + 丝绸/玉佩 PBR</b><br/>实时距离连线星核、解析弹跳触地爆星、LTC 丝绒光泽与玉佩通透质感</sub>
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

马良为 CK3、Victoria 3 和 EU5 提供材质、形变与程序化特效，运行时使用游戏现有的顶点和像素着色器管线。

**马良着色器**包含 24 个 `.fxh` 模块、32 组单 Pass 渲染基元和两张预烘焙 LUT。PBR、VFX 和原版补丁各有独立配置。游戏运行时无需安装 Python。

---

## 核心革新点

### 1. 高密度六波段光学 + 蓝噪波图集（`maliang_optics_lut.dds` & `maliang_noise_lut.dds`）
把 6 组物理光学积分与两张 `64×64` 周期 Void-and-Cluster 蓝噪波离线烘焙进同一张 `256×256` RGBA16F 单层纹理（**524 KB、1 Mip 彻底消除跨带渗色、显存直降 33%**），配合 `256×256` 9-Mip Perlin + 3 倍频倒置 Worley 细胞云气 + 无散旋度噪波图，运行时零额外采样器：
- **CIE 1931 32 波段复数 s/p 偏振 Airy 薄膜干涉**（含 $\pi$ 相位反转修正）：覆盖神话鳞甲/孔雀羽翼（`maliang_feather_irid`）与青铜氧化层金属包浆；`.a` 通道复用周期蓝噪波用于体积步进抖动。
- **4096-spp Heitz VNDF + 高度相关 Smith G2 Split-Sum + Charlie 绒光 + Kulla-Conty `E_avg`**：精准能量守恒，消除高粗糙度发灰与脏黑缝隙。
- **英雄级角色材质与全光源清漆**：
  - **真 Penner 6 高斯预积分皮肤 SSS（`maliang_skin` / `maliang_skin_face`）**：搭配阴影半影红散射、尺度无关屏幕空间曲率 `fwidth(GeoN)/fwidth(WorldPos)` 与双瓣（85% 表皮 + 15% 皮脂）镜面反射。
  - **三瓣柱面 Marschner/Chiang 方位角 LUT 发丝（`maliang_hair` / `maliang_hair_opaque`）**：无色白高光 R 角质层 + 对数黑色素吸收 TT/TRT 全光源透射。
  - **严格双表面眼睛（`maliang_eye`）**：先读未折射虹膜掩膜再对虹膜执行 Snell 角膜穹顶折射，支持全光源角膜高光、凹面虹膜对侧焦散、巩膜 SSS、下睑泪液弯月面与上睑阴影。
  - **新增天鹅绒（`maliang_velvet`）、结构色虹彩羽翼（`maliang_feather_irid`）、釉质牙齿（`maliang_teeth`）**，以及覆盖玉石、漆器、朝堂（12 光源清漆仅 30 寄存器）、鳞甲、潮湿镀膜与哥窑瓷的**全光源统一清漆与全内反射变暗**。
- **五域正交原子基元库（32 组单 Pass 基元）**：涵盖阴影明暗交界柔化、真各向异性 GGX、解析 LTC 绒光 + SGGX 微纤经纬、朝堂代表点面积光源、宋代哥窑 Voronoi 冰裂纹（`maliang_porcelain_ge`）、曜变天目 4 阶 Fraunhofer 衍射（`maliang_yohen_tenmoku`）、薄壁背光透射（`maliang_lantern_thin`）、国风水墨与青绿矿彩（`maliang_guofeng_ink`）、赛璐璐色阶（`maliang_cel_toon`）、积雪/墓尘（`maliang_snow_armor`）、3D 无缝 TPMS 螺旋曲面镂空玉雕（`maliang_gyroid_jade`）、木刻版画 CMYK 网点（`maliang_woodblock_print`）、5 采样对比自适应锐化（`maliang_crisp_heraldry`）、5 步浮雕 POM（`maliang_relief_pom`）、3 采样六边形去重复（`maliang_court_hex_pbr`）、2 层 8 神经元神经织锦 BTF（`maliang_neural_brocade`）、Beer-Lambert 玉石视差、IGN 薄纱透明（`maliang_silk_gauze`）与 5 套整身材质变身。

### 2. 精确余子式 LBS / 双四元数 DQS 蒙皮与 `C¹` 解析布料波纹
- 从 Clausewitz 压缩骨骼矩阵精确求 3×3 余子式法线矩阵，并以 **Frobenius 范数塌陷比**自动修复关节拧紧塌陷；可选一键切换 **双四元数蒙皮 DQS**（`maliang_silk_dqs`）及离线物理 **HDR16F 双行法线 VAT 顶点动画**（`maliang_vfx_vat_cloth`）。
- 宽袖、袍摆、缎带、垂珠与雅可比精确弯曲/翻页/螺旋变形完全在 VS 内闭式驱动，同步求偏导重建 `C¹` 切空间与 **Rodrigues 无扭转标架（RMF）**，且阴影 Pass 严格同步不脱节。

### 3. 无 Compute Shader 的 3D 体积云、真实光追与无状态 GPU 粒子引擎
所有体积步进、光追折射、粒子轨迹与连线均由「顶点属性 + 时间 `T`」闭式求解，零 CPU 更新开销、零 Compute Shader、完全帧率无关：
- **真 3D 体积云雾步进（`maliang_vfx_volumetric_cloud*`）**：基于 `volume` 封闭椭球代理壳 + Void-and-Cluster 蓝噪波起跳 + 粗/细空域跳过（最多 24 步，空区跨两步）+ 3 步太阳自阴影 + 3 阶归一化多重散射 + 前向门控粉霜 + `EnvironmentMap` 天空/地面反弹耦合 + 各向同性 Perlin-Worley 细胞云团 + 骨骼实时位移跟随。
- **真实 3D 相机光追特效**：包括解析 Schwarzschild 引力透镜环境贴图偏折 + 倾斜双像吸积盘 + $D^3$ 相对论多普勒红蓝移黑洞（`maliang_vfx_blackhole_core`，289 槽）、4 步牛顿迭代飘扬旗幡光追（`maliang_vfx_ray_banner`，249 槽）、凸十二面体双反弹全内反射宝石火彩（`maliang_vfx_gem_fire`）、4D $S^3$ Hopf 纤维丛光笼（`maliang_vfx_hopf_cage`）、Goursat 四次代数晶石（`maliang_vfx_goursat_crystal`）、单面片 3D 内景视差（`maliang_vfx_interior_room`）与晃动液体丹瓶（`maliang_vfx_liquid_vessel`）。
- **3D 粒子星网（`maliang_plexus.fxh`）、弹跳 Aux 爆星、残影与单 Pass 预乘火烟**：含 360° 相机视锥避脸（`MaliangFaceFrustumAvoid`）、屏幕像素宽度钳制（`MaliangClampScreenSize`）、比特精确整型 `pcg3d` 哈希、无奇点广告牌基架，以及预乘混合单 Pass 黑体焰 + 旋度炭烟（支持 `ML_CFG_FLAME_COLOR_A/B` 自定义 RGB 焰色）。

### 4. 双轨解耦、模块化极速编译与三游统一平台层
- **Track A（`gfx/FX/`，100% 零原版覆写）**：`maliang.shader`（**229 套 Effect**）+ 跨三游 **8 套** `maliang_map.shader`（含蒙皮单位 `maliang_map_skinned` + Shadow）+ **原生 EU5 Bindless `cw/mesh2` PBR 着色器**（`docs/maliang_eu5_mesh2.shader`，6 套 Effect）+ **4 套可选模块化精简 `.shader`**（`presets/modules/maliang_{pbr,vfx_volumetric,vfx_particles,vfx_procedural}.shader`，`install --modules` 按需装入大幅提速首次启动与理发馆编译）。
- **单源三游平台生成器（`tools/build_platforms.py`）**：统一生成并校验 CK3 / Vic3 / EU5 三套平台头（全局锁定 `MaliangNoiseLUT = Index 14`、`MaliangOpticsLUT = Index 15`、统一状态名前缀防多 Mod 冲突）。
- **Track B（`tools/maliang_patcher.py`，零副本实时原版补丁器）**：直接读取本机 Steam 游戏原版着色器按需注入零注释挂钩：CK3（`B1`–`B5`，含大地图 `pdxmesh.shader` 指令槽 减少约 47.5%与 3D 专属 AgX 调色）、Vic3（`B1`/`B3`/`B4`/`B5`）、EU5（`B1`/`B3`/`B4`/`B5`）。

### 5. 全链路双向 DCC 工具链与 CI 真编译门禁
- **158 项活跃参数（含 4 项线性 `float3` RGB 旋钮）**：按 `maliang_cfg_{pbr,vfx,trackb}.fxh` 三分配置，CLI 原生支持 `--set FLAME_COLOR_A=#11AAFF`（自动 sRGB→线性转换）与 `0.1,0.65,1.0` 格式。
- **双向免 DCC 网格与贴图流水线（`tools/maliang_mesh_packer.py`）**：
  - `export-glb` / `import-glb` 转换 Paradox `.mesh` 与 `.glb`。支持材质路径、UV0–2、切线、LOD、骨架、蒙皮和定位点。第三方工具若删除 glTF 的 `extras`，PDX 专有字段会丢失。
  - `pack-tex`：零依赖纯 Python 读取 PNG/TGA/DDS，直接打包 Paradox `properties.dds`（`R=AO, G=Spec, B=Metal, A=Rough`）与 `RRxG` 通道重排 `normal.dds`（带完整 Mip 链与可选 `texconv` BC7）。
  - `volume` / `plexus` / `billboard` / `cloth` / `inspect`：一键生成 3D 体积云代理壳、星网、粒子与原地蒙皮布料打包；同步升级 **Blender 3.6/4.x 插件**与 **Autodesk Maya 2020–2025 面板**（新增体积云代理壳生成与时间轴一键 VAT 烘焙）。
- **离线验证范围**
  - 本机用三款游戏的头文件离线编译了 1,434 个阶段，含三作地图和 EU5 的 mesh2。CK3、Vic3 使用 FXC，EU5 使用 DXC。
  - CI 用 `tests/mock_fx/` 和三份平台模板编译 1,932 项，覆盖 DXIL 和 Vulkan 1.1 SPIR-V，并用 `spirv-val` 校验。实际画面和帧时间需进游戏测试。

---

## CK3 像素着色器静态统计

基于 CK3 1.21.2 头文件、Windows SDK 10.0.26100.0 和 `fxc.exe /O3` 的一次离线编译。纹理指令计入 sample、ld 和 gather。临时寄存器取自 `dcl_temps`，无法据此推断 GPU 溢出或实际帧率。

| Effect | PS 指令槽 | 临时寄存器 | 纹理指令 | 说明 |
| --- | ---: | ---: | ---: | --- |
| `maliang_silk`（Track A） | 809 | 28 | 13 | EON 漫反射 + LTC 绒光 + SGGX 经纬 + 各向异性 GGX |
| `maliang_skin`（Track A） | 1,222 | 18 | 51 | Penner 6 高斯预积分 SSS + 半影红散射 + 双瓣表皮/皮脂高光 |
| `maliang_hair`（Track A） | 547 | 19 | 11 | 三瓣柱面 Marschner/Chiang 方位角 LUT 发丝 BSDF |
| `maliang_eye`（Track A） | 746 | 29 | 14 | 双表面 Snell 角膜折射 + 凹面虹膜焦散 + 下睑泪液弯月面 |
| `maliang_velvet`（新增） | 529 | 21 | 7 | 双瓣 Charlie/LTC 丝绒逆光绒毛 + 微织纹 |
| `maliang_feather_irid`（新增） | 587 | 26 | 10 | 32 波段 Airy 介质薄膜干涉结构色羽翼 + 羽丝各向异性 |
| `maliang_teeth`（新增） | 564 | 19 | 12 | 口腔遮蔽 + 牙釉质清漆与牙本质次表面散射 |
| `maliang_jade`（Track A） | 850 | 30 | 15 | Beer-Lambert 玉石 + 预提 Snell 内折射视差 + 全光源抛光清漆 |
| `maliang_bronze_lacquer`（Track A） | 921 | 33 | 15 | 复折射率金属菲涅尔 + Airy 氧化包浆 + 全光源漆器清漆 |
| `maliang_court_pbr`（Track A） | 754 | 30 | 19 | 12 光源皇家朝堂面积高光 + 全光源清漆 + 深黑布料兜底 |
| `maliang_porcelain_ge`（Track A） | 988 | 25 | 11 | 宋代哥窑 Voronoi 金丝铁线冰裂纹 + 归一化 SSS + 全光源双瓣釉面 |
| `maliang_vfx_volumetric_cloud` | 770 | 25 | 14 | 蓝噪波 3D 体积云步进 + 空域跳过 + 3 步太阳阴影 + 骨骼跟随 |
| `maliang_vfx_blackhole_core` | 289 | 9 | 3 | 真 3D 相机光追 Schwarzschild 引力透镜 + 双像吸积盘 + 多普勒 |
| `maliang_vfx_ray_banner` | 249 | 10 | 1 | 真 3D 相机射线 4 步牛顿迭代飘扬旗幡光追 |
| `maliang_vfx_saber_blade` | 90 | 4 | 2 | 解析 SDF 等离子剑光 + 自定义 RGB 湍流电弧光晕 |
| `pdxmesh::snap_to_terrain` | 1,696 → 890 | 23 → 13 | 66 → 51 | 启用 B2 后的静态指令槽减少约 47.5% |

---

## 快速上手

升级会保留已有配置。`.asset` 中指定了 `shader_file = "gfx/FX/maliang.shader"` 时请保留单体入口。Track B 在 Mod 根目录记录文件哈希，遇到未登记或被修改的文件会停止写入。确认旧补丁和新生成的文件完全一致后可用 `patches install --adopt-existing` 登记。

1. 一行命令为 **CK3 / Vic3 / EU5** 安装 Track A（零原版覆写；支持 `--modules pbr,volumetric` 按需装入极速模块化版本，`--engine eu5 --with-map` 自动装入 `loading_screen/` + `main_menu/gfx/FX/maliang_map.shader` + 原生 `maliang_eu5_mesh2.shader`）：
   ```bash
   python tools/maliang.py install --mod "你的Mod路径" --engine ck3 --with-map
   # 仅需 PBR 与体积云时可用模块化安装缩短首次着色器编译时间：
   python tools/maliang.py install --mod "你的Mod路径" --engine ck3 --modules pbr,volumetric
   ```
2. *（可选，支持 CK3 / Victoria 3 / EU5）* 如需额外增强原版肖像/朝堂（`B1`）、CK3 大地图提帧（`B2`）、水体光学（`B3`）、流彩泛光（`B4`）或 **3D 专属整体调色（`B5`，零 2D UI 污染）**：
   ```bash
   python tools/maliang.py patches install --engine ck3  --modules B1,B2,B3,B4,B5 --mod "你的CK3子Mod路径"
   python tools/maliang.py patches install --engine vic3 --modules B1,B3,B4,B5    --mod "你的Vic3子Mod路径"
   python tools/maliang.py patches install --engine eu5  --modules B1,B3,B4,B5    --mod "你的EU5子Mod路径"
   python tools/maliang.py --fx-dir "你的CK3子Mod路径/gfx/FX" grade ancient_scroll
   ```
3. 组合自定义着色器、调整 RGB/数值旋钮、打包资产与全面校验（修改后游戏内 `reloadfx all` 实时热重载）：
   ```bash
   python tools/maliang.py compose my_wet_jade_armor --domain dqs,pom --base jade,bronze --layer wet_coat,ink_outline -o gfx/FX/my_wet_jade_armor.shader
   python tools/maliang.py config --set FLAME_COLOR_A=#11AAFF --set SILK_SHEEN=1.20
   python tools/maliang_mesh_packer.py export-glb my_unit.mesh -o my_unit.glb
   python tools/maliang_mesh_packer.py import-glb my_unit.glb -o my_unit_rebuilt.mesh --override-shader maliang_silk_dyn
   python tools/maliang_mesh_packer.py pack-tex --rough rough.png --metal metal.png --normal norm.png --out-properties out_properties.dds --out-normal out_normal.dds
   python tools/maliang.py audit
   python tools/maliang.py check-mod "你的Mod路径" --engine ck3
   ```

完整三游移植、顶点打包协议与模块速查见 [docs/MANUAL_CN.md](docs/MANUAL_CN.md)。

---

## 开源协议

MIT License — 详见 [LICENSE](LICENSE)。欢迎在任意 Paradox Mod、大型架空项目或开源着色器库中自由复用。
