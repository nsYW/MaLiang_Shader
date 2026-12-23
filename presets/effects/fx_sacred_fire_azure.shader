Includes = {
	"maliang/maliang_user_config.fxh"
	"maliang/maliang_vanilla_core.fxh"
	"maliang/maliang_platform.fxh"
	"maliang/maliang_states.fxh"
	"maliang/maliang_math.fxh"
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

Effect fx_sacred_fire_azure
{
	VertexShader = "VS_maliang_flame_tongue"
	PixelShader = "PS_maliang_flame_tongue"
	BlendState = "maliang_rt_premul"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_BODY_FIRE" "MALIANG_UV1_EMBED" "ML_OV_FLAME_SPEED 1.35f" "ML_OV_FLAME_INTENSITY 1.28f" "ML_OV_GLOBAL_TURBULENCE 1.30f" "ML_OV_BLOOM_STRENGTH 1.05f" "ML_OV_BLOOM_SATURATION 2.10f" }
}
