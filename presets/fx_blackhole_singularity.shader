Includes = {
	"maliang/maliang_cfg_pbr.fxh"
	"maliang/maliang_cfg_vfx.fxh"
	"maliang/maliang_vanilla_core.fxh"
	"maliang/maliang_platform.fxh"
	"maliang/maliang_states.fxh"
	"maliang/maliang_math.fxh"
	"maliang/maliang_atoms.fxh"
	"maliang/maliang_physics.fxh"
	"maliang/maliang_form.fxh"
}

Effect fx_blackhole_singularity
{
	VertexShader = "VS_maliang_blackhole_stream"
	PixelShader = "PS_maliang_blackhole_stream"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "ML_OV_BH_PULL_SPEED 0.48f" "ML_OV_BH_TWIST 6.80f" "ML_OV_BH_STRETCH 3.10f" "ML_OV_GLOBAL_GLOW 1.25f" }
}
