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

Effect fx_plexus_tight_nodes
{
	VertexShader = "VS_maliang_plexus_nodes"
	PixelShader = "PS_maliang_plexus_nodes"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "ML_OV_PLEXUS_LINE_DIST 22.00f" "ML_OV_PHYS_TURB_AMP 9.50f" "ML_OV_GLOBAL_GLOW 1.18f" }
}

Effect fx_plexus_tight_edges
{
	VertexShader = "VS_maliang_plexus_edges"
	PixelShader = "PS_maliang_plexus_edges"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "ML_OV_PLEXUS_LINE_DIST 22.00f" "ML_OV_PLEXUS_LINE_WIDTH 0.40f" "ML_OV_PHYS_TURB_AMP 9.50f" }
}

Effect fx_plexus_tight_facets
{
	VertexShader = "VS_maliang_plexus_facets"
	PixelShader = "PS_maliang_plexus_facets"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "ML_OV_PLEXUS_FACET_DIST 20.00f" "ML_OV_PLEXUS_FACET_ALPHA 0.26f" "ML_OV_PHYS_TURB_AMP 9.50f" }
}
