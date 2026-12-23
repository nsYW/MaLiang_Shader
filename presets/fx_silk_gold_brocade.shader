Includes = {
	"maliang/maliang_user_config.fxh"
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

Effect fx_silk_gold_brocade
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_SILK" "MALIANG_SKIP_CURVATURE" "MALIANG_CLOTH_DYN" "MALIANG_UV1_EMBED" "PDX_MESH_BLENDSHAPES" "ML_OV_SILK_SHEEN 1.35f" "ML_OV_SILK_GLINT 1.55f" "ML_OV_DYN_WIND_AMP 1.25f" }
}

Effect fx_silk_gold_brocadeShadow
{
	VertexShader = "VS_maliang_shadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "MALIANG_CLOTH_DYN" "MALIANG_UV1_EMBED" "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" "ML_OV_DYN_WIND_AMP 1.25f" }
}
