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
	"maliang/maliang_particles.fxh"
	"maliang/maliang_vfx_special.fxh"
	"maliang/maliang_primitives.fxh"
	"maliang/maliang_plexus.fxh"
	"maliang/maliang_form.fxh"
}

Effect maliang_silk
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_SILK" "MALIANG_SKIP_CURVATURE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_silkShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_silk_dyn
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_SILK" "MALIANG_SKIP_CURVATURE" "MALIANG_CLOTH_DYN" "MALIANG_UV1_EMBED" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_silk_dynShadow
{
	VertexShader = "VS_maliang_shadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "MALIANG_CLOTH_DYN" "MALIANG_UV1_EMBED" "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_jade
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_JADE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_jadeShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_jade_dyn
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_JADE" "MALIANG_CLOTH_DYN" "MALIANG_UV1_EMBED" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_jade_dynShadow
{
	VertexShader = "VS_maliang_shadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "MALIANG_CLOTH_DYN" "MALIANG_UV1_EMBED" "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_bronze_lacquer
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_BRONZE_LACQUER" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_bronze_lacquerShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_bronze_lacquer_dyn
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_BRONZE_LACQUER" "MALIANG_CLOTH_DYN" "MALIANG_UV1_EMBED" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_bronze_lacquer_dynShadow
{
	VertexShader = "VS_maliang_shadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "MALIANG_CLOTH_DYN" "MALIANG_UV1_EMBED" "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_mythic_scale
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_MYTHIC_SCALE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_mythic_scaleShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_mythic_scale_dyn
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_MYTHIC_SCALE" "MALIANG_CLOTH_DYN" "MALIANG_UV1_EMBED" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_mythic_scale_dynShadow
{
	VertexShader = "VS_maliang_shadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "MALIANG_MYTHIC_SCALE" "MALIANG_CLOTH_DYN" "MALIANG_UV1_EMBED" "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_hair
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	BlendState = "maliang_alpha_to_coverage"
	RasterizerState = "maliang_no_cull"
	Defines = { "MALIANG_HAIR" "MALIANG_SKIP_CURVATURE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_hairShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_feather_fur
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	BlendState = "maliang_alpha_to_coverage"
	RasterizerState = "maliang_no_cull"
	Defines = { "MALIANG_FEATHER_FUR" "MALIANG_SKIP_CURVATURE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_feather_furShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_court_pbr
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_COURT_PBR" }
}

Effect maliang_court_pbrShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" }
}

Effect maliang_court_pbr_selection
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_court_selection"
}

Effect maliang_skin
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_SKIN" "MALIANG_SKIP_CURVATURE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_skinShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_skin_face
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_SKIN" "MALIANG_SKIP_CURVATURE" "ENABLE_TEXTURE_OVERRIDE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_skin_faceShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_eye
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_EYE" "MALIANG_SKIP_CURVATURE" }
}

Effect maliang_eyeShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" }
}

Effect maliang_hair_opaque
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_HAIR" "MALIANG_HAIR_OPAQUE" "MALIANG_SKIP_CURVATURE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_hair_opaqueShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_silk_varied
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_SILK" "MALIANG_SKIP_CURVATURE" "VARIATIONS_ENABLED" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_silk_variedShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_silk_varied_a2c
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	BlendState = "maliang_alpha_to_coverage"
	RasterizerState = "maliang_no_cull"
	Defines = { "MALIANG_SILK" "MALIANG_SKIP_CURVATURE" "VARIATIONS_ENABLED" "MALIANG_A2C_SHARPEN" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_silk_varied_a2cShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_silk_coa
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_SILK" "MALIANG_SKIP_CURVATURE" "COA_ENABLED" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_silk_coaShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_silk_coa_varied
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_SILK" "MALIANG_SKIP_CURVATURE" "COA_ENABLED" "VARIATIONS_ENABLED" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_silk_coa_variedShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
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

Effect maliang_vfx_spirit3d_hand_flame
{
	VertexShader = "VS_maliang_billboard"
	PixelShader = "PS_maliang_vol_puff"
	BlendState = "maliang_rt_premul"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_FIRE_PLUME" }
}

Effect maliang_vfx_torch_flame
{
	VertexShader = "VS_maliang_billboard"
	PixelShader = "PS_maliang_vol_puff"
	BlendState = "maliang_rt_premul"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_FIRE_PLUME" "MALIANG_TORCH_FIRE" }
}

Effect maliang_vfx_phoenix_flame_body
{
	VertexShader = "VS_maliang_billboard"
	PixelShader = "PS_maliang_vol_puff"
	BlendState = "maliang_rt_premul"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_FIRE_PLUME" "MALIANG_BODY_FIRE" }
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

Effect maliang_vfx_mist_drift_alpha
{
	VertexShader = "VS_maliang_billboard"
	PixelShader = "PS_maliang_vol_puff"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_MIST_EXPAND" "MALIANG_RISE_H 24.0f" "MALIANG_RISE_SPD 0.13f" "MALIANG_FLOW_X -14.0f" "MALIANG_SWAY_AMP 5.0f" "MALIANG_SPIN_SPD 0.30f" }
}

Effect maliang_vfx_mist_radial_alpha
{
	VertexShader = "VS_maliang_billboard"
	PixelShader = "PS_maliang_vol_puff"
	BlendState = "maliang_rt_alpha"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_MIST_EXPAND" "MALIANG_RADIAL_EXPAND" "MALIANG_MIST_RADIAL_BOOST" "MALIANG_EXPAND_DIST 86.0f" "MALIANG_RISE_H 10.0f" "MALIANG_RISE_SPD 0.16f" "MALIANG_SWAY_AMP 4.5f" "MALIANG_SPIN_SPD 0.36f" }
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

Effect maliang_vfx_comet_orbit_add
{
	VertexShader = "VS_maliang_orbit_quad"
	PixelShader = "PS_maliang_comet"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_VS_COMET" }
}

Effect maliang_vfx_comet_hand_add
{
	VertexShader = "VS_maliang_orbit_quad"
	PixelShader = "PS_maliang_comet"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_VS_COMET" "MALIANG_HAND_UP" }
}

Effect maliang_vfx_comet_fingertip_add
{
	VertexShader = "VS_maliang_orbit_quad"
	PixelShader = "PS_maliang_comet"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_VS_COMET" "MALIANG_HAND_UP" "MALIANG_FINGERTIP" }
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

Effect maliang_vfx_particles_calm
{
	VertexShader = "VS_maliang_billboard"
	PixelShader = "PS_maliang_sprite"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_RISE_H 32.0f" "MALIANG_RISE_SPD 0.19f" "MALIANG_SWAY_AMP 6.4f" "MALIANG_SPIN_SPD 0.78f" }
}

Effect maliang_vfx_particles_ember
{
	VertexShader = "VS_maliang_billboard"
	PixelShader = "PS_maliang_sprite"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_RISE_H 40.0f" "MALIANG_RISE_SPD 0.28f" "MALIANG_SWAY_AMP 7.0f" "MALIANG_SPIN_SPD 1.25f" "MALIANG_ORBIT_RAD 14.0f" }
}

Effect maliang_vfx_particles_radial
{
	VertexShader = "VS_maliang_billboard"
	PixelShader = "PS_maliang_sprite"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_RADIAL_EXPAND" "MALIANG_EXPAND_DIST 78.0f" "MALIANG_RISE_H 12.0f" "MALIANG_RISE_SPD 0.24f" "MALIANG_SWAY_AMP 4.2f" "MALIANG_SPIN_SPD 1.15f" }
}

Effect maliang_vfx_particles_hand
{
	VertexShader = "VS_maliang_billboard"
	PixelShader = "PS_maliang_sprite"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_HAND_UP" "MALIANG_RISE_H 7.5f" "MALIANG_RISE_SPD 0.58f" "MALIANG_SWAY_AMP 1.8f" "MALIANG_ORBIT_RAD 1.2f" "MALIANG_SPIN_SPD 1.45f" }
}

Effect maliang_vfx_particles_fingertip
{
	VertexShader = "VS_maliang_billboard"
	PixelShader = "PS_maliang_sprite"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_HAND_UP" "MALIANG_FINGERTIP" "MALIANG_RISE_H 5.5f" "MALIANG_RISE_SPD 0.65f" "MALIANG_SWAY_AMP 1.0f" "MALIANG_ORBIT_RAD 0.75f" "MALIANG_SPIN_SPD 1.65f" }
}

Effect maliang_vfx_calligraphy_body
{
	VertexShader = "VS_maliang_orbit_quad"
	PixelShader = "PS_maliang_sprite"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_CALLIGRAPHY" }
}

Effect maliang_vfx_calligraphy_hand
{
	VertexShader = "VS_maliang_orbit_quad"
	PixelShader = "PS_maliang_sprite"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_CALLIGRAPHY" "MALIANG_HAND_UP" }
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

Effect maliang_vfx_eye_sparks
{
	VertexShader = "VS_maliang_billboard"
	PixelShader = "PS_maliang_sprite"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_EYE_SPARK" }
}

Effect maliang_vfx_vortex_taiji_batch
{
	VertexShader = "VS_maliang_vortex"
	PixelShader = "PS_maliang_vortex"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_VORTEX_BATCH" "MALIANG_VORTEX_TAIJI" }
}

Effect maliang_vfx_vortex_cyclone_batch
{
	VertexShader = "VS_maliang_vortex"
	PixelShader = "PS_maliang_vortex"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_VORTEX_BATCH" "MALIANG_VORTEX_TORNADO" }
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

Effect maliang_vfx_ink_wash
{
	VertexShader = "VS_maliang_billboard"
	PixelShader = "PS_maliang_vol_puff"
	BlendState = "maliang_rt_alpha"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_MIST_EXPAND" "MALIANG_INK_WASH" "MALIANG_RISE_H 22.0f" "MALIANG_RISE_SPD 0.10f" "MALIANG_FLOW_X -10.0f" "MALIANG_SWAY_AMP 6.5f" "MALIANG_SPIN_SPD 0.22f" }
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

Effect maliang_vfx_summer_fireflies
{
	VertexShader = "VS_maliang_billboard"
	PixelShader = "PS_maliang_sprite"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_MORPH_FIREFLY" "MALIANG_FIREFLY_MOTION" "MALIANG_RISE_H 24.0f" "MALIANG_RISE_SPD 0.18f" "MALIANG_SWAY_AMP 12.5f" }
}

Effect maliang_vfx_plexus_astral_nodes
{
	VertexShader = "VS_maliang_plexus_nodes"
	PixelShader = "PS_maliang_plexus_nodes"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
}

Effect maliang_vfx_plexus_astral_edges
{
	VertexShader = "VS_maliang_plexus_edges"
	PixelShader = "PS_maliang_plexus_edges"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
}

Effect maliang_vfx_plexus_astral_facets
{
	VertexShader = "VS_maliang_plexus_facets"
	PixelShader = "PS_maliang_plexus_facets"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
}

Effect maliang_vfx_plexus_head_nodes
{
	VertexShader = "VS_maliang_plexus_nodes"
	PixelShader = "PS_maliang_plexus_nodes"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_HEAD_SPACE" }
}

Effect maliang_vfx_plexus_head_edges
{
	VertexShader = "VS_maliang_plexus_edges"
	PixelShader = "PS_maliang_plexus_edges"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_HEAD_SPACE" }
}

Effect maliang_vfx_plexus_head_facets
{
	VertexShader = "VS_maliang_plexus_facets"
	PixelShader = "PS_maliang_plexus_facets"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_HEAD_SPACE" }
}

Effect maliang_vfx_plexus_prism_nodes
{
	VertexShader = "VS_maliang_plexus_nodes"
	PixelShader = "PS_maliang_plexus_nodes"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_PLEXUS_PRISM" }
}

Effect maliang_vfx_plexus_prism_edges
{
	VertexShader = "VS_maliang_plexus_edges"
	PixelShader = "PS_maliang_plexus_edges"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_PLEXUS_PRISM" }
}

Effect maliang_vfx_plexus_prism_facets
{
	VertexShader = "VS_maliang_plexus_facets"
	PixelShader = "PS_maliang_plexus_facets"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_PLEXUS_PRISM" }
}

Effect maliang_vfx_plexus_bounce_nodes
{
	VertexShader = "VS_maliang_plexus_nodes"
	PixelShader = "PS_maliang_plexus_nodes"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_PLEXUS_BOUNCE" }
}

Effect maliang_vfx_plexus_bounce_edges
{
	VertexShader = "VS_maliang_plexus_edges"
	PixelShader = "PS_maliang_plexus_edges"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_PLEXUS_BOUNCE" }
}

Effect maliang_vfx_plexus_bounce_facets
{
	VertexShader = "VS_maliang_plexus_facets"
	PixelShader = "PS_maliang_plexus_facets"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_PLEXUS_BOUNCE" }
}

Effect maliang_vfx_aux_bounce_sparks
{
	VertexShader = "VS_maliang_aux_burst"
	PixelShader = "PS_maliang_aux_burst"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
}

Effect maliang_vfx_trail_bounce
{
	VertexShader = "VS_maliang_trail"
	PixelShader = "PS_maliang_trail"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_TRAIL_BOUNCE" }
}

Effect maliang_vfx_trail_firefly
{
	VertexShader = "VS_maliang_trail"
	PixelShader = "PS_maliang_trail"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
}

Effect maliang_vfx_form_silk
{
	VertexShader = "VS_maliang_form"
	PixelShader = "PS_maliang_form"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
}

Effect maliang_vfx_form_mandala
{
	VertexShader = "VS_maliang_form"
	PixelShader = "PS_maliang_form"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_FORM_KALEIDO" }
}

Effect maliang_vfx_blackhole_core
{
	VertexShader = "VS_maliang_ribbon"
	PixelShader = "PS_maliang_blackhole_core"
	BlendState = "maliang_rt_alpha"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_UV1_EMBED" "MALIANG_WAVE_AMP 0.35f" "MALIANG_WAVE_SPD 0.65f" }
}

Effect maliang_vfx_blackhole_stream
{
	VertexShader = "VS_maliang_blackhole_stream"
	PixelShader = "PS_maliang_blackhole_stream"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
}

Effect maliang_vfx_getcolor_3d
{
	VertexShader = "VS_maliang_getcolor"
	PixelShader = "PS_maliang_getcolor"
	BlendState = "maliang_rt_alpha"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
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

Effect maliang_neural_brocade
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_NEURAL_BROCADE" "MALIANG_SILK" "MALIANG_SKIP_CURVATURE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_neural_brocadeShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_silk_gauze
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	RasterizerState = "maliang_no_cull"
	Defines = { "MALIANG_SILK" "MALIANG_IGN_GAUZE" "MALIANG_SKIP_CURVATURE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_silk_gauzeShadow
{
	VertexShader = "VS_maliang_shadow_clip"
	PixelShader = "PS_maliang_shadow_clip"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "MALIANG_IGN_GAUZE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_vfx_dissolve_burn
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	RasterizerState = "maliang_no_cull"
	Defines = { "MALIANG_BRONZE_LACQUER" "MALIANG_BURN_DISSOLVE" "MALIANG_DISSOLVE_ANIM" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_vfx_dissolve_burnShadow
{
	VertexShader = "VS_maliang_shadow_clip"
	PixelShader = "PS_maliang_shadow_clip"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "MALIANG_BURN_DISSOLVE" "MALIANG_DISSOLVE_ANIM" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_vfx_dissolve_jade
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	RasterizerState = "maliang_no_cull"
	Defines = { "MALIANG_JADE" "MALIANG_BURN_DISSOLVE" "MALIANG_DISSOLVE_ANIM" "MALIANG_DISSOLVE_JADE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_vfx_dissolve_jadeShadow
{
	VertexShader = "VS_maliang_shadow_clip"
	PixelShader = "PS_maliang_shadow_clip"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "MALIANG_BURN_DISSOLVE" "MALIANG_DISSOLVE_ANIM" "MALIANG_DISSOLVE_JADE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_statue_gold
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_BRONZE_LACQUER" "ML_OV_MORPH_MODE 1" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_statue_goldShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_statue_jade
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_JADE" "ML_OV_MORPH_MODE 2" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_statue_jadeShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_statue_terracotta
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "ML_OV_MORPH_MODE 3" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_statue_terracottaShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_frost_body
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_JADE" "ML_OV_MORPH_MODE 4" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_frost_bodyShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_ember_body
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "ML_OV_MORPH_MODE 5" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_ember_bodyShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_vfx_vat_cloth
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	RasterizerState = "maliang_no_cull"
	Defines = { "MALIANG_VAT_DEFORM" "MALIANG_VAT_PBR" "MALIANG_SILK" "MALIANG_SKIP_CURVATURE" "MALIANG_UV1_EMBED" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_vfx_vat_clothShadow
{
	VertexShader = "VS_maliang_shadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "MALIANG_VAT_DEFORM" "MALIANG_UV1_EMBED" "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_relief_pom
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_BRONZE_LACQUER" "MALIANG_RELIEF_POM" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_relief_pomShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_court_hex_pbr
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_COURT_PBR" "MALIANG_HEX_TILE" }
}

Effect maliang_court_hex_pbrShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" }
}

Effect maliang_silk_dqs
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_SILK" "MALIANG_DQS_SKIN" "MALIANG_SKIP_CURVATURE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_silk_dqsShadow
{
	VertexShader = "VS_maliang_shadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "MALIANG_DQS_SKIN" "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_ink_outline
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_SILK" "MALIANG_INK_OUTLINE" "MALIANG_SKIP_CURVATURE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_ink_outlineShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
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

Effect maliang_vfx_mir_surface
{
	VertexShader = "VS_maliang_mir_surface"
	PixelShader = "PS_maliang_mir_surface"
	BlendState = "maliang_rt_alpha"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
}

Effect maliang_vfx_shine_rays
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_shine_rays"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
}

Effect maliang_vfx_scroll_unroll
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	RasterizerState = "maliang_no_cull"
	Defines = { "MALIANG_SILK" "MALIANG_SCROLL_UNROLL" "MALIANG_SKIP_CURVATURE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_vfx_scroll_unrollShadow
{
	VertexShader = "VS_maliang_shadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "MALIANG_SCROLL_UNROLL" "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_vfx_shatter
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	RasterizerState = "maliang_no_cull"
	Defines = { "MALIANG_BRONZE_LACQUER" "MALIANG_SHATTER_FX" "MALIANG_UV1_EMBED" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_vfx_shatterShadow
{
	VertexShader = "VS_maliang_shadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "MALIANG_SHATTER_FX" "MALIANG_UV1_EMBED" "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_vfx_shatter_reassemble
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	RasterizerState = "maliang_no_cull"
	Defines = { "MALIANG_JADE" "MALIANG_SHATTER_FX" "MALIANG_SHATTER_REVERSE" "MALIANG_UV1_EMBED" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_vfx_shatter_reassembleShadow
{
	VertexShader = "VS_maliang_shadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "MALIANG_SHATTER_FX" "MALIANG_SHATTER_REVERSE" "MALIANG_UV1_EMBED" "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_wet_bronze
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_BRONZE_LACQUER" "MALIANG_WET_SURFACE" "ML_OV_WETNESS 0.85f" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_wet_bronzeShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_wet_silk
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_SILK" "MALIANG_WET_SURFACE" "ML_OV_WETNESS 0.78f" "MALIANG_SKIP_CURVATURE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_wet_silkShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_court_masonry_aa
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_COURT_PBR" "MALIANG_HEX_TILE" "MALIANG_SEAM_AA" }
}

Effect maliang_court_masonry_aaShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" }
}

Effect maliang_vfx_ray_banner
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_ray_banner"
	BlendState = "maliang_rt_alpha"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
}

Effect maliang_porcelain_ge
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_PORCELAIN_CRACKLE" "MALIANG_BURLEY_SSS" "MALIANG_WEINGARTEN_AA" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_porcelain_geShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_yohen_tenmoku
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_BRONZE_LACQUER" "MALIANG_DIFFRACTION" "MALIANG_ANALYTIC_THINFILM" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_yohen_tenmokuShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_lantern_thin
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	RasterizerState = "maliang_no_cull"
	Defines = { "MALIANG_THIN_WALLED" "MALIANG_SKIP_CURVATURE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_lantern_thinShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_guofeng_ink
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_GUOFENG_INK" "MALIANG_INK_OUTLINE" "MALIANG_SKIP_CURVATURE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_guofeng_inkShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_cel_toon
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_CEL_TOON" "MALIANG_INK_OUTLINE" "MALIANG_SKIP_CURVATURE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_cel_toonShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_cel_hair
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	BlendState = "maliang_alpha_to_coverage"
	RasterizerState = "maliang_no_cull"
	Defines = { "MALIANG_HAIR" "MALIANG_CEL_TOON" "MALIANG_CEL_HAIR" "MALIANG_SKIP_CURVATURE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_cel_hairShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_snow_armor
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_BRONZE_LACQUER" "MALIANG_TOPCOAT_ACCUM" "MALIANG_BODY_AO_SHADOW" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_snow_armorShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_dust_statue
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_COURT_PBR" "MALIANG_TOPCOAT_ACCUM" "MALIANG_TOPCOAT_DUST" }
}

Effect maliang_dust_statueShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" }
}

Effect maliang_gyroid_jade
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	RasterizerState = "maliang_no_cull"
	Defines = { "MALIANG_JADE" "MALIANG_GYROID_CARVE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_gyroid_jadeShadow
{
	VertexShader = "VS_maliang_shadow_clip"
	PixelShader = "PS_maliang_shadow_clip"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "MALIANG_GYROID_CARVE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_woodblock_print
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_HALFTONE" "MALIANG_WOODBLOCK" "MALIANG_INK_OUTLINE" "MALIANG_SKIP_CURVATURE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_woodblock_printShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_crisp_heraldry
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_SILK" "MALIANG_NEAREST_AA" "MALIANG_SHARPEN_CAS" "MALIANG_NORMAL_R_EMISSIVE" "MALIANG_SKIP_CURVATURE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_crisp_heraldryShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_flow_silk
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_SILK" "MALIANG_FLOW_UV" "MALIANG_SKIP_CURVATURE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_flow_silkShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_hex_shield
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	RasterizerState = "maliang_no_cull"
	Defines = { "MALIANG_HEX_SHIELD" "MALIANG_SKIP_CURVATURE" }
}

Effect maliang_hex_shieldShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" }
}

Effect maliang_holo_glitch
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	RasterizerState = "maliang_no_cull"
	Defines = { "MALIANG_HOLO_GLITCH" "MALIANG_SKIP_CURVATURE" }
}

Effect maliang_holo_glitchShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" }
}

Effect maliang_page_curl
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	RasterizerState = "maliang_no_cull"
	Defines = { "MALIANG_SILK" "MALIANG_PAGE_CURL" "MALIANG_SKIP_CURVATURE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_page_curlShadow
{
	VertexShader = "VS_maliang_shadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "MALIANG_PAGE_CURL" "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_barr_banner
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	RasterizerState = "maliang_no_cull"
	Defines = { "MALIANG_SILK" "MALIANG_DEFORM_BARR" "MALIANG_SKIP_CURVATURE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_barr_bannerShadow
{
	VertexShader = "VS_maliang_shadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "MALIANG_DEFORM_BARR" "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_pga_relic
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_JADE" "MALIANG_PGA_SCREW" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_pga_relicShadow
{
	VertexShader = "VS_maliang_shadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "MALIANG_PGA_SCREW" "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_vfx_liquid_vessel
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_liquid_vessel"
	BlendState = "maliang_rt_alpha"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
}

Effect maliang_vfx_liquid_vesselShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" }
}

Effect maliang_vfx_interior_room
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_interior_room"
	BlendState = "maliang_rt_opaque"
	RasterizerState = "maliang_back_cull"
	DepthStencilState = "maliang_depth_rw"
}

Effect maliang_vfx_interior_roomShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" }
}

Effect maliang_vfx_gem_fire
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_gem_fire"
	BlendState = "maliang_rt_alpha"
	RasterizerState = "maliang_back_cull"
	DepthStencilState = "maliang_depth_ro"
}

Effect maliang_vfx_gem_fireShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" }
}

Effect maliang_vfx_pocket_universe
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pocket_universe"
	BlendState = "maliang_rt_alpha"
	RasterizerState = "maliang_back_cull"
	DepthStencilState = "maliang_depth_ro"
}

Effect maliang_vfx_pocket_universeShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" }
}

Effect maliang_vfx_optical_flare
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_optical_flare"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
}

Effect maliang_vfx_droste_runes
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_sacred_geometry"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
}

Effect maliang_vfx_hopf_cage
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_sacred_geometry"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_GEO_HOPF" }
}

Effect maliang_vfx_hyperbolic_mirror
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_sacred_geometry"
	BlendState = "maliang_rt_alpha"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_GEO_HYPERBOLIC" }
}

Effect maliang_vfx_goursat_crystal
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_sacred_geometry"
	BlendState = "maliang_rt_alpha"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_GEO_GOURSAT" }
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

Effect maliang_velvet
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_VELVET" "MALIANG_SKIP_CURVATURE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_velvetShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_feather_irid
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	BlendState = "maliang_alpha_to_coverage"
	RasterizerState = "maliang_no_cull"
	Defines = { "MALIANG_FEATHER" "MALIANG_SKIP_CURVATURE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_feather_iridShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_teeth
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_TEETH" "MALIANG_SKIP_CURVATURE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_teethShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}
