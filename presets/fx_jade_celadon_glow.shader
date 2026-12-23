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

Effect fx_jade_celadon_glow
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_JADE" "PDX_MESH_BLENDSHAPES" "ML_OV_JADE_SSS 1.45f" "ML_OV_JADE_PARALLAX 1.38f" "ML_OV_TONEGUARD_CEIL 1.45f" }
}

Effect fx_jade_celadon_glowShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}
