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
	"maliang/maliang_particles.fxh"
	"maliang/maliang_primitives.fxh"
	"maliang/maliang_plexus.fxh"
}

Effect maliang_vfx_spirit3d_hand_flame
{
	VertexShader = "VS_maliang_billboard"
	PixelShader = "PS_maliang_vol_puff"
	BlendState = "maliang_rt_premul"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_FIRE_PLUME" }
}

Effect maliang_vfx_torch_flame
{
	VertexShader = "VS_maliang_billboard"
	PixelShader = "PS_maliang_vol_puff"
	BlendState = "maliang_rt_premul"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_FIRE_PLUME" "MALIANG_TORCH_FIRE" }
}

Effect maliang_vfx_phoenix_flame_body
{
	VertexShader = "VS_maliang_billboard"
	PixelShader = "PS_maliang_vol_puff"
	BlendState = "maliang_rt_premul"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_FIRE_PLUME" "MALIANG_BODY_FIRE" }
}

Effect maliang_vfx_mist_drift_alpha
{
	VertexShader = "VS_maliang_billboard"
	PixelShader = "PS_maliang_vol_puff"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_MIST_EXPAND" "MALIANG_RISE_H 24.0f" "MALIANG_RISE_SPD 0.13f" "MALIANG_FLOW_X -14.0f" "MALIANG_SWAY_AMP 5.0f" "MALIANG_SPIN_SPD 0.30f" }
}

Effect maliang_vfx_mist_radial_alpha
{
	VertexShader = "VS_maliang_billboard"
	PixelShader = "PS_maliang_vol_puff"
	BlendState = "maliang_rt_alpha"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_MIST_EXPAND" "MALIANG_RADIAL_EXPAND" "MALIANG_MIST_RADIAL_BOOST" "MALIANG_EXPAND_DIST 86.0f" "MALIANG_RISE_H 10.0f" "MALIANG_RISE_SPD 0.16f" "MALIANG_SWAY_AMP 4.5f" "MALIANG_SPIN_SPD 0.36f" }
}

Effect maliang_vfx_comet_orbit_add
{
	VertexShader = "VS_maliang_orbit_quad"
	PixelShader = "PS_maliang_comet"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_VS_COMET" }
}

Effect maliang_vfx_comet_hand_add
{
	VertexShader = "VS_maliang_orbit_quad"
	PixelShader = "PS_maliang_comet"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_VS_COMET" "MALIANG_HAND_UP" }
}

Effect maliang_vfx_comet_fingertip_add
{
	VertexShader = "VS_maliang_orbit_quad"
	PixelShader = "PS_maliang_comet"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_VS_COMET" "MALIANG_HAND_UP" "MALIANG_FINGERTIP" }
}

Effect maliang_vfx_particles_calm
{
	VertexShader = "VS_maliang_billboard"
	PixelShader = "PS_maliang_sprite"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_RISE_H 32.0f" "MALIANG_RISE_SPD 0.19f" "MALIANG_SWAY_AMP 6.4f" "MALIANG_SPIN_SPD 0.78f" }
}

Effect maliang_vfx_particles_ember
{
	VertexShader = "VS_maliang_billboard"
	PixelShader = "PS_maliang_sprite"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_RISE_H 40.0f" "MALIANG_RISE_SPD 0.28f" "MALIANG_SWAY_AMP 7.0f" "MALIANG_SPIN_SPD 1.25f" "MALIANG_ORBIT_RAD 14.0f" }
}

Effect maliang_vfx_particles_radial
{
	VertexShader = "VS_maliang_billboard"
	PixelShader = "PS_maliang_sprite"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_RADIAL_EXPAND" "MALIANG_EXPAND_DIST 78.0f" "MALIANG_RISE_H 12.0f" "MALIANG_RISE_SPD 0.24f" "MALIANG_SWAY_AMP 4.2f" "MALIANG_SPIN_SPD 1.15f" }
}

Effect maliang_vfx_particles_hand
{
	VertexShader = "VS_maliang_billboard"
	PixelShader = "PS_maliang_sprite"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_HAND_UP" "MALIANG_RISE_H 7.5f" "MALIANG_RISE_SPD 0.58f" "MALIANG_SWAY_AMP 1.8f" "MALIANG_ORBIT_RAD 1.2f" "MALIANG_SPIN_SPD 1.45f" }
}

Effect maliang_vfx_particles_fingertip
{
	VertexShader = "VS_maliang_billboard"
	PixelShader = "PS_maliang_sprite"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_HAND_UP" "MALIANG_FINGERTIP" "MALIANG_RISE_H 5.5f" "MALIANG_RISE_SPD 0.65f" "MALIANG_SWAY_AMP 1.0f" "MALIANG_ORBIT_RAD 0.75f" "MALIANG_SPIN_SPD 1.65f" }
}

Effect maliang_vfx_calligraphy_body
{
	VertexShader = "VS_maliang_orbit_quad"
	PixelShader = "PS_maliang_sprite"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_CALLIGRAPHY" }
}

Effect maliang_vfx_calligraphy_hand
{
	VertexShader = "VS_maliang_orbit_quad"
	PixelShader = "PS_maliang_sprite"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_CALLIGRAPHY" "MALIANG_HAND_UP" }
}

Effect maliang_vfx_eye_sparks
{
	VertexShader = "VS_maliang_billboard"
	PixelShader = "PS_maliang_sprite"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_EYE_SPARK" }
}

Effect maliang_vfx_vortex_taiji_batch
{
	VertexShader = "VS_maliang_vortex"
	PixelShader = "PS_maliang_vortex"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_VORTEX_BATCH" "MALIANG_VORTEX_TAIJI" }
}

Effect maliang_vfx_vortex_cyclone_batch
{
	VertexShader = "VS_maliang_vortex"
	PixelShader = "PS_maliang_vortex"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_VORTEX_BATCH" "MALIANG_VORTEX_TORNADO" }
}

Effect maliang_vfx_ink_wash
{
	VertexShader = "VS_maliang_billboard"
	PixelShader = "PS_maliang_vol_puff"
	BlendState = "maliang_rt_alpha"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_MIST_EXPAND" "MALIANG_INK_WASH" "MALIANG_RISE_H 22.0f" "MALIANG_RISE_SPD 0.10f" "MALIANG_FLOW_X -10.0f" "MALIANG_SWAY_AMP 6.5f" "MALIANG_SPIN_SPD 0.22f" }
}

Effect maliang_vfx_summer_fireflies
{
	VertexShader = "VS_maliang_billboard"
	PixelShader = "PS_maliang_sprite"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_MORPH_FIREFLY" "MALIANG_FIREFLY_MOTION" "MALIANG_RISE_H 24.0f" "MALIANG_RISE_SPD 0.18f" "MALIANG_SWAY_AMP 12.5f" }
}

Effect maliang_vfx_plexus_astral_nodes
{
	VertexShader = "VS_maliang_plexus_nodes"
	PixelShader = "PS_maliang_plexus_nodes"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
}

Effect maliang_vfx_plexus_astral_edges
{
	VertexShader = "VS_maliang_plexus_edges"
	PixelShader = "PS_maliang_plexus_edges"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
}

Effect maliang_vfx_plexus_astral_facets
{
	VertexShader = "VS_maliang_plexus_facets"
	PixelShader = "PS_maliang_plexus_facets"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
}

Effect maliang_vfx_plexus_head_nodes
{
	VertexShader = "VS_maliang_plexus_nodes"
	PixelShader = "PS_maliang_plexus_nodes"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_HEAD_SPACE" }
}

Effect maliang_vfx_plexus_head_edges
{
	VertexShader = "VS_maliang_plexus_edges"
	PixelShader = "PS_maliang_plexus_edges"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_HEAD_SPACE" }
}

Effect maliang_vfx_plexus_head_facets
{
	VertexShader = "VS_maliang_plexus_facets"
	PixelShader = "PS_maliang_plexus_facets"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_HEAD_SPACE" }
}

Effect maliang_vfx_plexus_prism_nodes
{
	VertexShader = "VS_maliang_plexus_nodes"
	PixelShader = "PS_maliang_plexus_nodes"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_PLEXUS_PRISM" }
}

Effect maliang_vfx_plexus_prism_edges
{
	VertexShader = "VS_maliang_plexus_edges"
	PixelShader = "PS_maliang_plexus_edges"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_PLEXUS_PRISM" }
}

Effect maliang_vfx_plexus_prism_facets
{
	VertexShader = "VS_maliang_plexus_facets"
	PixelShader = "PS_maliang_plexus_facets"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_PLEXUS_PRISM" }
}

Effect maliang_vfx_plexus_bounce_nodes
{
	VertexShader = "VS_maliang_plexus_nodes"
	PixelShader = "PS_maliang_plexus_nodes"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_PLEXUS_BOUNCE" }
}

Effect maliang_vfx_plexus_bounce_edges
{
	VertexShader = "VS_maliang_plexus_edges"
	PixelShader = "PS_maliang_plexus_edges"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_PLEXUS_BOUNCE" }
}

Effect maliang_vfx_plexus_bounce_facets
{
	VertexShader = "VS_maliang_plexus_facets"
	PixelShader = "PS_maliang_plexus_facets"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_PLEXUS_BOUNCE" }
}

Effect maliang_vfx_aux_bounce_sparks
{
	VertexShader = "VS_maliang_aux_burst"
	PixelShader = "PS_maliang_aux_burst"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
}

Effect maliang_vfx_trail_bounce
{
	VertexShader = "VS_maliang_trail"
	PixelShader = "PS_maliang_trail"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_TRAIL_BOUNCE" }
}

Effect maliang_vfx_trail_firefly
{
	VertexShader = "VS_maliang_trail"
	PixelShader = "PS_maliang_trail"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
}
