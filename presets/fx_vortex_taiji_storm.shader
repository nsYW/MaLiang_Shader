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

Effect fx_vortex_taiji_storm
{
	VertexShader = "VS_maliang_vortex"
	PixelShader = "PS_maliang_vortex"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_VORTEX_BATCH" "MALIANG_VORTEX_TAIJI" "ML_OV_VORTEX_SWIRL_TWIST 4.60f" "ML_OV_VORTEX_KEPLER_SHEAR 3.20f" "ML_OV_VORTEX_FUNNEL_DEPTH 24.00f" "ML_OV_VORTEX_TURB_AMP 6.80f" "ML_OV_VORTEX_SPIN_SPEED 1.95f" "ML_OV_VORTEX_ALPHA 0.92f" }
}
