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

Effect fx_sacred_fire_azure
{
	VertexShader = "VS_maliang_flame_tongue"
	PixelShader = "PS_maliang_flame_tongue"
	BlendState = "maliang_rt_premul"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_BODY_FIRE" "MALIANG_UV1_EMBED" "ML_OV_FLAME_SPEED 1.35f" "ML_OV_FLAME_INTENSITY 1.28f" "ML_OV_FLAME_TINT_MIX 1.00f" "ML_OV_FLAME_COLOR_A float3(0.08f,0.62f,1.00f)" "ML_OV_FLAME_COLOR_B float3(0.76f,0.96f,1.00f)" "ML_OV_GLOBAL_TURBULENCE 1.30f" "ML_OV_GLOBAL_GLOW 1.30f" }
}
