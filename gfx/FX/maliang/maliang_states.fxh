RasterizerState maliang_no_cull
{
	CullMode = "none"
}

RasterizerState rasterizer_no_culling
{
	CullMode = "none"
}

RasterizerState maliang_back_cull
{
	CullMode = "back"
}

RasterizerState maliang_front_cull
{
	CullMode = "front"
}

RasterizerState maliang_shadow_rs
{
	DepthBias = 40000
	SlopeScaleDepthBias = 2
}

BlendState maliang_rt_opaque
{
	BlendEnable = no
	WriteMask = "RED|GREEN|BLUE|ALPHA"
}

BlendState maliang_alpha_to_coverage
{
	BlendEnable = yes
	SourceBlend = "SRC_ALPHA"
	DestBlend = "INV_SRC_ALPHA"
	AlphaToCoverage = yes
	WriteMask = "RED|GREEN|BLUE|ALPHA"
}

BlendState maliang_rt_alpha
{
	BlendEnable = yes
	SourceBlend = "SRC_ALPHA"
	DestBlend = "INV_SRC_ALPHA"
	SourceAlpha = "ONE"
	DestAlpha = "INV_SRC_ALPHA"
	WriteMask = "RED|GREEN|BLUE|ALPHA"
}

BlendState maliang_rt_additive
{
	BlendEnable = yes
	SourceBlend = "SRC_ALPHA"
	DestBlend = "ONE"
	SourceAlpha = "ONE"
	DestAlpha = "INV_SRC_ALPHA"
	WriteMask = "RED|GREEN|BLUE|ALPHA"
}

BlendState maliang_rt_premul
{
	BlendEnable = yes
	SourceBlend = "ONE"
	DestBlend = "INV_SRC_ALPHA"
	SourceAlpha = "ONE"
	DestAlpha = "INV_SRC_ALPHA"
	WriteMask = "RED|GREEN|BLUE|ALPHA"
}

DepthStencilState maliang_depth_rw
{
	DepthEnable = yes
	DepthWriteEnable = yes
}

DepthStencilState maliang_depth_ro
{
	DepthEnable = yes
	DepthWriteEnable = no
}
