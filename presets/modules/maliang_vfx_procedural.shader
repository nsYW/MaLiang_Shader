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
	"maliang/maliang_form.fxh"
}

Effect maliang_vfx_form_silk
{
	VertexShader = "VS_maliang_form"
	PixelShader = "PS_maliang_form"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
}

Effect maliang_vfx_form_mandala
{
	VertexShader = "VS_maliang_form"
	PixelShader = "PS_maliang_form"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_FORM_KALEIDO" }
}

Effect maliang_vfx_blackhole_core
{
	VertexShader = "VS_maliang_ribbon"
	PixelShader = "PS_maliang_blackhole_core"
	BlendState = "maliang_rt_alpha"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_UV1_EMBED" "MALIANG_WAVE_AMP 0.35f" "MALIANG_WAVE_SPD 0.65f" }
}

Effect maliang_vfx_blackhole_stream
{
	VertexShader = "VS_maliang_blackhole_stream"
	PixelShader = "PS_maliang_blackhole_stream"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
}

Effect maliang_vfx_getcolor_3d
{
	VertexShader = "VS_maliang_getcolor"
	PixelShader = "PS_maliang_getcolor"
	BlendState = "maliang_rt_alpha"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
}

Effect maliang_vfx_mir_surface
{
	VertexShader = "VS_maliang_mir_surface"
	PixelShader = "PS_maliang_mir_surface"
	BlendState = "maliang_rt_alpha"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
}

Effect maliang_vfx_shine_rays
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_shine_rays"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
}

Effect maliang_vfx_ray_banner
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_ray_banner"
	BlendState = "maliang_rt_alpha"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
}

Effect maliang_vfx_liquid_vessel
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_liquid_vessel"
	BlendState = "maliang_rt_alpha"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
}

Effect maliang_vfx_liquid_vesselShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" }
}

Effect maliang_vfx_interior_room
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_interior_room"
	BlendState = "maliang_rt_opaque"
	RasterizerState = "maliang_back_cull"
	DepthStencilState = "maliang_depth_rw"
}

Effect maliang_vfx_interior_roomShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" }
}

Effect maliang_vfx_gem_fire
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_gem_fire"
	BlendState = "maliang_rt_alpha"
	RasterizerState = "maliang_back_cull"
	DepthStencilState = "maliang_depth_ro"
}

Effect maliang_vfx_gem_fireShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" }
}

Effect maliang_vfx_pocket_universe
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pocket_universe"
	BlendState = "maliang_rt_alpha"
	RasterizerState = "maliang_back_cull"
	DepthStencilState = "maliang_depth_ro"
}

Effect maliang_vfx_pocket_universeShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" }
}

Effect maliang_vfx_optical_flare
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_optical_flare"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
}

Effect maliang_vfx_droste_runes
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_sacred_geometry"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
}

Effect maliang_vfx_hopf_cage
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_sacred_geometry"
	BlendState = "maliang_rt_additive"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_GEO_HOPF" }
}

Effect maliang_vfx_hyperbolic_mirror
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_sacred_geometry"
	BlendState = "maliang_rt_alpha"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_GEO_HYPERBOLIC" }
}

Effect maliang_vfx_goursat_crystal
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_sacred_geometry"
	BlendState = "maliang_rt_alpha"
	RasterizerState = "maliang_no_cull"
	DepthStencilState = "maliang_depth_ro"
	Defines = { "MALIANG_GEO_GOURSAT" }
}
