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

Effect fx_form_mandala_12fold
{
	VertexShader = "VS_maliang_form"
	PixelShader = "PS_maliang_form"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_FORM_KALEIDO" "ML_OV_FORM_KALEIDO_FOLDS 12.00f" "ML_OV_FORM_DISPLACE 18.50f" "ML_OV_FORM_FLOW_SPD 0.68f" "ML_OV_FORM_TWIST 1.55f" "ML_OV_FORM_DISPERSE 0.75f" }
}
