Includes = {
	"maliang/maliang_cfg_pbr.fxh"
	"maliang/maliang_cfg_vfx.fxh"
	"maliang/maliang_vanilla_core.fxh"
	"maliang/maliang_platform.fxh"
	"maliang/maliang_states.fxh"
	"maliang/maliang_math.fxh"
	"maliang/maliang_atoms.fxh"
	"maliang/maliang_physics.fxh"
	"maliang/maliang_skinning.fxh"
	"maliang/maliang_dynamics.fxh"
	"maliang/maliang_lighting.fxh"
	"maliang/maliang_materials.fxh"
	"maliang/maliang_vfx_special.fxh"
}

Effect maliang_vfx_pbr3d_orbit
{
	VertexShader = "VS_maliang_mesh_anim"
	PixelShader = "PS_maliang_vfx_3d"
	BlendState = "maliang_rt_opaque"
	RasterizerState = "maliang_back_cull"
	DepthStencilState = "maliang_depth_rw"
	Defines = { "MALIANG_UV1_EMBED" }
}

Effect maliang_vfx_pbr3d_orbitShadow
{
	VertexShader = "VS_maliang_mesh_anim_shadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "MALIANG_UV1_EMBED" "PDXMESH_DISABLE_DITHERED_OPACITY" }
}

Effect maliang_vfx_pbr3d_armillary
{
	VertexShader = "VS_maliang_mesh_anim"
	PixelShader = "PS_maliang_vfx_3d"
	BlendState = "maliang_rt_opaque"
	RasterizerState = "maliang_back_cull"
	DepthStencilState = "maliang_depth_rw"
	Defines = { "MALIANG_VS_ARMILLARY" "MALIANG_UV1_EMBED" }
}

Effect maliang_vfx_pbr3d_armillaryShadow
{
	VertexShader = "VS_maliang_mesh_anim_shadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "MALIANG_VS_ARMILLARY" "MALIANG_UV1_EMBED" "PDXMESH_DISABLE_DITHERED_OPACITY" }
}

Effect maliang_vfx_pbr3d_hand
{
	VertexShader = "VS_maliang_mesh_anim"
	PixelShader = "PS_maliang_vfx_3d"
	BlendState = "maliang_rt_opaque"
	RasterizerState = "maliang_back_cull"
	DepthStencilState = "maliang_depth_rw"
	Defines = { "MALIANG_HAND_UP" "MALIANG_UV1_EMBED" "MALIANG_ORBIT_SPD 0.78f" "MALIANG_BOB_AMP 1.6f" "MALIANG_BOB_SPD 2.4f" }
}

Effect maliang_vfx_pbr3d_handShadow
{
	VertexShader = "VS_maliang_mesh_anim_shadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "MALIANG_HAND_UP" "MALIANG_UV1_EMBED" "MALIANG_ORBIT_SPD 0.78f" "MALIANG_BOB_AMP 1.6f" "MALIANG_BOB_SPD 2.4f" "PDXMESH_DISABLE_DITHERED_OPACITY" }
}

Effect maliang_vfx_pbr3d_leaf
{
	VertexShader = "VS_maliang_mesh_anim"
	PixelShader = "PS_maliang_vfx_3d"
	BlendState = "maliang_rt_alpha"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_VS_LEAF" "MALIANG_UV1_EMBED" }
}

Effect maliang_vfx_pbr3d_leafShadow
{
	VertexShader = "VS_maliang_mesh_anim_shadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "MALIANG_VS_LEAF" "MALIANG_UV1_EMBED" }
}

Effect maliang_vfx_pbr3d_snow
{
	VertexShader = "VS_maliang_mesh_anim"
	PixelShader = "PS_maliang_vfx_3d"
	BlendState = "maliang_rt_alpha"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_VS_LEAF" "MALIANG_SNOW_CRYSTAL" "MALIANG_UV1_EMBED" }
}

Effect maliang_vfx_pbr3d_snowShadow
{
	VertexShader = "VS_maliang_mesh_anim_shadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "MALIANG_VS_LEAF" "MALIANG_UV1_EMBED" }
}

Effect maliang_vfx_spirit3d_dragon
{
	VertexShader = "VS_maliang_mesh_anim"
	PixelShader = "PS_maliang_vfx_3d"
	BlendState = "maliang_rt_opaque"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_rw"
	Defines = { "MALIANG_VS_DRAGON" "MALIANG_DRAGON_PBR" "MALIANG_UV1_EMBED" }
}

Effect maliang_vfx_spirit3d_dragonShadow
{
	VertexShader = "VS_maliang_mesh_anim_shadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "MALIANG_VS_DRAGON" "MALIANG_UV1_EMBED" "PDXMESH_DISABLE_DITHERED_OPACITY" }
}

Effect maliang_vfx_spirit3d_lotus
{
	VertexShader = "VS_maliang_mesh_anim"
	PixelShader = "PS_maliang_vfx_3d"
	BlendState = "maliang_rt_alpha"
	RasterizerState = "maliang_back_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_SPIRIT_PBR" "MALIANG_LOTUS_BREATHE" "MALIANG_UV1_EMBED" "MALIANG_ORBIT_SPD 0.14f" "MALIANG_BOB_AMP 2.6f" "MALIANG_BOB_SPD 1.50f" }
}

Effect maliang_vfx_spirit3d_lotusShadow
{
	VertexShader = "VS_maliang_mesh_anim_shadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "MALIANG_LOTUS_BREATHE" "MALIANG_UV1_EMBED" "MALIANG_ORBIT_SPD 0.14f" "MALIANG_BOB_AMP 2.6f" "MALIANG_BOB_SPD 1.50f" "PDXMESH_DISABLE_DITHERED_OPACITY" }
}

Effect maliang_vfx_spirit3d_orbit_add
{
	VertexShader = "VS_maliang_mesh_anim"
	PixelShader = "PS_maliang_vfx_3d"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_SPIRIT_UNLIT" "MALIANG_SPIRIT_FLOW" "MALIANG_UV1_EMBED" }
}

Effect maliang_vfx_spirit3d_hand_qi
{
	VertexShader = "VS_maliang_mesh_anim"
	PixelShader = "PS_maliang_vfx_3d"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_HAND_UP" "MALIANG_SPIRIT_UNLIT" "MALIANG_SPIRIT_FLOW" "MALIANG_UV1_EMBED" "MALIANG_ORBIT_SPD 1.30f" "MALIANG_BOB_AMP 1.2f" "MALIANG_BOB_SPD 2.9f" }
}

Effect maliang_vfx_spirit3d_fingertip
{
	VertexShader = "VS_maliang_mesh_anim"
	PixelShader = "PS_maliang_vfx_3d"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_HAND_UP" "MALIANG_FINGERTIP" "MALIANG_SPIRIT_UNLIT" "MALIANG_SPIRIT_FLOW" "MALIANG_UV1_EMBED" "MALIANG_ORBIT_SPD 1.65f" "MALIANG_BOB_AMP 0.55f" "MALIANG_BOB_SPD 3.2f" }
}

Effect maliang_vfx_flame_tongue_hand
{
	VertexShader = "VS_maliang_flame_tongue"
	PixelShader = "PS_maliang_flame_tongue"
	BlendState = "maliang_rt_premul"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_UV1_EMBED" }
}

Effect maliang_vfx_flame_tongue_torch
{
	VertexShader = "VS_maliang_flame_tongue"
	PixelShader = "PS_maliang_flame_tongue"
	BlendState = "maliang_rt_premul"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_TORCH_FIRE" "MALIANG_UV1_EMBED" }
}

Effect maliang_vfx_flame_tongue_body
{
	VertexShader = "VS_maliang_flame_tongue"
	PixelShader = "PS_maliang_flame_tongue"
	BlendState = "maliang_rt_premul"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_BODY_FIRE" "MALIANG_UV1_EMBED" }
}

Effect maliang_vfx_ground_array_cw
{
	VertexShader = "VS_maliang_mesh_anim"
	PixelShader = "PS_maliang_uv_fx"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_ORBIT_SPD 0.22f" "MALIANG_BOB_AMP 0.0f" }
}

Effect maliang_vfx_ground_array_ccw
{
	VertexShader = "VS_maliang_mesh_anim"
	PixelShader = "PS_maliang_uv_fx"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_ORBIT_SPD -0.40f" "MALIANG_BOB_AMP 0.0f" }
}

Effect maliang_vfx_radial_qi_alpha
{
	VertexShader = "VS_maliang_ribbon"
	PixelShader = "PS_maliang_veil_cloud"
	BlendState = "maliang_rt_alpha"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_RADIAL_QI" "MALIANG_UV1_EMBED" "MALIANG_WAVE_AMP 1.0f" "MALIANG_WAVE_SPD 1.1f" }
}

Effect maliang_vfx_haze_veil_alpha
{
	VertexShader = "VS_maliang_ribbon"
	PixelShader = "PS_maliang_veil_cloud"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_UV1_EMBED" }
}

Effect maliang_vfx_aurora_veil_add
{
	VertexShader = "VS_maliang_ribbon"
	PixelShader = "PS_maliang_veil_cloud"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_AURORA" "MALIANG_UV1_EMBED" "MALIANG_WAVE_AMP 2.8f" "MALIANG_WAVE_SPD 1.45f" }
}

Effect maliang_vfx_sword_trails_add
{
	VertexShader = "VS_maliang_ribbon"
	PixelShader = "PS_maliang_uv_fx"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_FX_TRAIL" "MALIANG_UV1_EMBED" "MALIANG_WAVE_AMP 2.8f" "MALIANG_WAVE_SPD 2.2f" }
}

Effect maliang_vfx_lightning_body
{
	VertexShader = "VS_maliang_lightning"
	PixelShader = "PS_maliang_lightning"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_UV1_EMBED" }
}

Effect maliang_vfx_lightning_hand
{
	VertexShader = "VS_maliang_lightning"
	PixelShader = "PS_maliang_lightning"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_HAND_UP" "MALIANG_UV1_EMBED" }
}

Effect maliang_vfx_backdrop_cw
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_uv_fx"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_FX_BACKDROP" }
}

Effect maliang_vfx_backdrop_ccw
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_uv_fx"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_FX_BACKDROP" "MALIANG_ROT_CCW" }
}

Effect maliang_vfx_ring_cw
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_uv_fx"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_FX_RING" }
}

Effect maliang_vfx_ring_ccw
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_uv_fx"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_FX_RING" "MALIANG_ROT_CCW" }
}

Effect maliang_vfx_eye_core
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_eye_vfx"
	BlendState = "maliang_rt_alpha"
	RasterizerState = "maliang_back_cull"
	DepthStencilState = "maliang_depth_ro"
}

Effect maliang_vfx_eye_wisps
{
	VertexShader = "VS_maliang_ribbon"
	PixelShader = "PS_maliang_eye_vfx"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_EYE_WISP" "MALIANG_UV1_EMBED" }
}

Effect maliang_vfx_turb_vortex_taiji
{
	VertexShader = "VS_maliang_ribbon"
	PixelShader = "PS_maliang_turb_vortex"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_UV1_EMBED" "MALIANG_WAVE_AMP 1.1f" "MALIANG_WAVE_SPD 1.25f" }
}

Effect maliang_vfx_vortex_ribbon_taiji
{
	VertexShader = "VS_maliang_vortex_shell"
	PixelShader = "PS_maliang_vortex_ribbon"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_UV1_EMBED" "MALIANG_VORTEX_CY 112.0f" }
}

Effect maliang_vfx_cyclone_shell_batch
{
	VertexShader = "VS_maliang_vortex_shell"
	PixelShader = "PS_maliang_vortex_ribbon"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_CYCLONE_BATCH" "MALIANG_UV1_EMBED" }
}

Effect maliang_vfx_constellation_web
{
	VertexShader = "VS_maliang_ribbon"
	PixelShader = "PS_maliang_constellation"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_UV1_EMBED" "MALIANG_WAVE_AMP 0.85f" "MALIANG_WAVE_SPD 0.65f" }
}

Effect maliang_vfx_godrays
{
	VertexShader = "VS_maliang_ribbon"
	PixelShader = "PS_maliang_godrays"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_UV1_EMBED" "MALIANG_WAVE_AMP 1.15f" "MALIANG_WAVE_SPD 0.52f" }
}

Effect maliang_vfx_ritual_ripples
{
	VertexShader = "VS_maliang_ribbon"
	PixelShader = "PS_maliang_ritual_ripple"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_UV1_EMBED" "MALIANG_WAVE_AMP 0.55f" "MALIANG_WAVE_SPD 0.85f" }
}

Effect maliang_vfx_pbr3d_slicer
{
	VertexShader = "VS_maliang_mesh_anim"
	PixelShader = "PS_maliang_vfx_3d"
	BlendState = "maliang_rt_opaque"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_rw"
	Defines = { "MALIANG_SLICER_POP" "MALIANG_TWIST_DEFORM" "MALIANG_UV1_EMBED" }
}

Effect maliang_vfx_pbr3d_slicerShadow
{
	VertexShader = "VS_maliang_mesh_anim_shadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "MALIANG_SLICER_POP" "MALIANG_TWIST_DEFORM" "MALIANG_UV1_EMBED" "PDXMESH_DISABLE_DITHERED_OPACITY" }
}

Effect maliang_vfx_pbr3d_bezier
{
	VertexShader = "VS_maliang_mesh_anim"
	PixelShader = "PS_maliang_vfx_3d"
	BlendState = "maliang_rt_opaque"
	RasterizerState = "maliang_back_cull"
	DepthStencilState = "maliang_depth_rw"
	Defines = { "MALIANG_BEZIER_PATH" "MALIANG_UV1_EMBED" }
}

Effect maliang_vfx_pbr3d_bezierShadow
{
	VertexShader = "VS_maliang_mesh_anim_shadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "MALIANG_BEZIER_PATH" "MALIANG_UV1_EMBED" "PDXMESH_DISABLE_DITHERED_OPACITY" }
}

Effect maliang_vfx_saber_blade
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_saber_blade"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
}

Effect maliang_vfx_saber_thunder
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_saber_blade"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_SABER_THUNDER" }
}

Effect maliang_vfx_tao_knot
{
	VertexShader = "VS_maliang_tao_knot"
	PixelShader = "PS_maliang_vfx_3d"
	BlendState = "maliang_rt_alpha"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_SPIRIT_PBR" "MALIANG_UV1_EMBED" }
}

Effect maliang_vfx_tao_knotShadow
{
	VertexShader = "VS_maliang_tao_knot_shadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "MALIANG_UV1_EMBED" "PDXMESH_DISABLE_DITHERED_OPACITY" }
}

Effect maliang_vfx_volumetric_cloud
{
	VertexShader = "VS_maliang_vol_proxy"
	PixelShader = "PS_maliang_vol_cloud"
	BlendState = "maliang_rt_premul"
	RasterizerState = "maliang_front_cull"
	DepthStencilState = "maliang_depth_ro"
}

Effect maliang_vfx_volumetric_cloud_gold
{
	VertexShader = "VS_maliang_vol_proxy"
	PixelShader = "PS_maliang_vol_cloud"
	BlendState = "maliang_rt_premul"
	RasterizerState = "maliang_front_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_VOL_GOLD" }
}

Effect maliang_vfx_volumetric_cloud_ziqi
{
	VertexShader = "VS_maliang_vol_proxy"
	PixelShader = "PS_maliang_vol_cloud"
	BlendState = "maliang_rt_premul"
	RasterizerState = "maliang_front_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_VOL_ZIQI" }
}

Effect maliang_vfx_volumetric_cloud_ink
{
	VertexShader = "VS_maliang_vol_proxy"
	PixelShader = "PS_maliang_vol_cloud"
	BlendState = "maliang_rt_premul"
	RasterizerState = "maliang_front_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_VOL_INK" }
}

Effect maliang_vfx_volumetric_cloud_body
{
	VertexShader = "VS_maliang_vol_proxy"
	PixelShader = "PS_maliang_vol_cloud"
	BlendState = "maliang_rt_premul"
	RasterizerState = "maliang_front_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_VOL_BODY_SPACE" }
}

Effect maliang_vfx_volumetric_cloud_vortex
{
	VertexShader = "VS_maliang_vol_proxy"
	PixelShader = "PS_maliang_vol_cloud"
	BlendState = "maliang_rt_premul"
	RasterizerState = "maliang_front_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_VOL_VORTEX" }
}
