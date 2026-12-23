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

Effect fx_bezier_delay_ribbon
{
	VertexShader = "VS_maliang_mesh_anim"
	PixelShader = "PS_maliang_vfx_3d"
	BlendState = "maliang_rt_opaque"
	RasterizerState = "maliang_back_cull"
	DepthStencilState = "maliang_depth_rw"
	Defines = { "MALIANG_BEZIER_PATH" "MALIANG_UV1_EMBED" "ML_OV_BEZIER_P1 0.08f" "ML_OV_BEZIER_P2 0.96f" "ML_OV_DELAY_STEP 0.24f" }
}
