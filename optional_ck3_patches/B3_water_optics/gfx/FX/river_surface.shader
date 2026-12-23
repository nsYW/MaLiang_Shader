Includes = {
	"jomini/jomini_river_surface.fxh"
	"jomini/jomini_fog_of_war.fxh"
	"standardfuncsgfx.fxh"
	"cw/pdxterrain.fxh"
	"shadow_tint.fxh"
	"clouds.fxh"
	"maliang/maliang_user_config.fxh"
	"maliang/maliang_vanilla_core.fxh"
}

PixelShader =
{
	TextureSampler FogOfWarAlpha
	{
		Ref = JominiFogOfWar
		MagFilter = "Linear"
		MinFilter = "Linear"
		MipFilter = "Linear"
		SampleModeU = "Wrap"
		SampleModeV = "Wrap"
	}

	TextureSampler ShadowMap
	{
		Ref = PdxShadowmap
		MagFilter = "Linear"
		MinFilter = "Linear"
		MipFilter = "Linear"
		SampleModeU = "Clamp"
		SampleModeV = "Clamp"
		CompareFunction = less_equal
		SamplerType = "Compare"
	}

	MainCode PS_surface
	{
		Input = "VS_OUTPUT_RIVER"
		Output = "PDX_COLOR"
		Code
		[[
			static const float3 CloudyColor = float3( 0.0f, 0.01f, 0.02f );

			PDX_MAIN
			{
				const float ZoomBlendOut = clamp( ( 1.0f - _WaterZoomedInZoomedOutFactor ) * 2.0f, 0.0f, 1.0f );
				clip( ZoomBlendOut - 1e-5 );
				SWaterOutput ROut = CalcRiverAdvanced( Input );
				float4 Color = ROut._Color;
				Color.a *= 1.0f - FlatMapLerp;
				Color.a *= ZoomBlendOut;
				clip( Color.a - 1e-5 );
				float3 ToCam = normalize( CameraPosition.xyz - Input.WorldSpacePos );
				MaliangCoreWaterEnhance( Input.WorldSpacePos, ROut._Depth, ROut._Normal, ToCam, _WaterToSunDir, 1.0f, _WaterZoomedInZoomedOutFactor, JOMINIWATER_GlobalTime, 1.0f, ML_CFG_WATER_DEPTH_OPTICS, ML_CFG_WATER_MICRO_GLINT, Color.rgb );
				Color.rgb = MaliangCoreToneGuard( Color.rgb, ML_CFG_TONEGUARD_KNEE + 0.22f, ML_CFG_TONEGUARD_CEIL + 0.35f, ML_CFG_VANILLA_TONEGUARD );

				Color.rgb = ApplyFogOfWar( Color.rgb, Input.WorldSpacePos, FogOfWarAlpha );
				Color.rgb = ApplyMapDistanceFogWithoutFoW( Color.rgb, Input.WorldSpacePos );

				return Color;
			}
		]]
	}
}

DepthStencilState DepthStencilState
{
	DepthEnable = yes
	DepthWriteEnable = no
	StencilEnable = yes
	FrontStencilPassOp = replace
	StencilRef = 2
}

Effect river_surface
{
	VertexShader = "VertexShader"
	PixelShader = "PS_surface"
	Defines = { "RIVER" }
}
