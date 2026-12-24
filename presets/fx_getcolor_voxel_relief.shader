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

Effect fx_getcolor_voxel_relief
{
	VertexShader = "VS_maliang_getcolor"
	PixelShader = "PS_maliang_getcolor"
	BlendState = "maliang_rt_alpha"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "ML_OV_GETCOLOR_DEPTH 26.00f" "ML_OV_GETCOLOR_SCATTER 10.00f" "ML_OV_DELAY_STEP 0.14f" }
}
