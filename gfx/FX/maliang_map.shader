Includes = {
	"cw/pdxterrain.fxh"
	"cw/pdxmesh.fxh"
	"cw/utility.fxh"
	"cw/shadow.fxh"
	"cw/camera.fxh"
	"cw/heightmap.fxh"
	"jomini/jomini_fog.fxh"
	"jomini/map_lighting.fxh"
	"jomini/jomini_fog_of_war.fxh"
	"jomini/jomini_mapobject.fxh"
	"constants.fxh"
	"bordercolor.fxh"
	"standardfuncsgfx.fxh"
	"shadow_tint.fxh"
	"lowspec.fxh"
	"dynamic_masks.fxh"
	"clouds.fxh"
	"province_effects.fxh"
	"maliang/maliang_cfg_pbr.fxh"
	"maliang/maliang_vanilla_core.fxh"
}

PixelShader =
{
	TextureSampler DiffuseMap
	{
		Index = 0
		MagFilter = "Linear"
		MinFilter = "Linear"
		MipFilter = "Linear"
		SampleModeU = "Wrap"
		SampleModeV = "Wrap"
	}
	TextureSampler PropertiesMap
	{
		Index = 1
		MagFilter = "Linear"
		MinFilter = "Linear"
		MipFilter = "Linear"
		SampleModeU = "Wrap"
		SampleModeV = "Wrap"
	}
	TextureSampler NormalMap
	{
		Index = 2
		MagFilter = "Linear"
		MinFilter = "Linear"
		MipFilter = "Linear"
		SampleModeU = "Wrap"
		SampleModeV = "Wrap"
	}
	TextureSampler EnvironmentMap
	{
		Ref = JominiEnvironmentMap
		MagFilter = "Linear"
		MinFilter = "Linear"
		MipFilter = "Linear"
		SampleModeU = "Clamp"
		SampleModeV = "Clamp"
		Type = "Cube"
	}
	TextureSampler ShadowTexture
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
	TextureSampler FogOfWarAlpha
	{
		Ref = JominiFogOfWar
		MagFilter = "Linear"
		MinFilter = "Linear"
		MipFilter = "Linear"
		SampleModeU = "Wrap"
		SampleModeV = "Wrap"
	}
}

VertexStruct VS_OUTPUT_MALIANG_MAP
{
	float4 Position      : PDX_POSITION;
	float3 Normal        : TEXCOORD0;
	float3 Tangent       : TEXCOORD1;
	float3 Bitangent     : TEXCOORD2;
	float2 UV0           : TEXCOORD3;
	float2 UV1           : TEXCOORD4;
	float3 WorldSpacePos : TEXCOORD5;
	uint   InstanceIndex : TEXCOORD6;
};

VertexShader =
{
	MainCode VS_maliang_map
	{
		Input = "VS_INPUT_PDXMESHSTANDARD"
		Output = "VS_OUTPUT_MALIANG_MAP"
		Code
		[[
			PDX_MAIN
			{
				VS_OUTPUT_PDXMESH In = PdxMeshVertexShaderStandard( Input );
				VS_OUTPUT_MALIANG_MAP Out;
				Out.Position = In.Position;
				Out.Normal = In.Normal;
				Out.Tangent = In.Tangent;
				Out.Bitangent = In.Bitangent;
				Out.UV0 = In.UV0;
				Out.UV1 = In.UV1;
				Out.WorldSpacePos = In.WorldSpacePos;
				Out.InstanceIndex = Input.InstanceIndices.y;
				return Out;
			}
		]]
	}
}

PixelShader =
{
	Code
	[[
		float4 MaliangMapGetUserData( uint InstanceIndex, int DataOffset )
		{
			return Data[ InstanceIndex + PDXMESH_USER_DATA_OFFSET + DataOffset ];
		}
	]]

	MainCode PS_maliang_map
	{
		Input = "VS_OUTPUT_MALIANG_MAP"
		Output = "PDX_COLOR"
		Code
		[[
			static const float MaliangMapColorOverlayStrength = 0.30f;
			static const float MaliangMapColorOverlayBright   = 0.10f;

			PDX_MAIN
			{
				float2 UV0 = Input.UV0;
				float4 Diffuse = PdxTex2D( DiffuseMap, UV0 );
				float4 Properties = PdxTex2D( PropertiesMap, UV0 );
				float4 NormalRaw = PdxTex2D( NormalMap, UV0 );

				Diffuse.a = PdxMeshApplyOpacity( Diffuse.a, Input.Position.xy, PdxMeshGetOpacity( Input.InstanceIndex ) );

				#ifdef USER_COLOR
					float3 UserColor1 = MaliangMapGetUserData( Input.InstanceIndex, 0 ).rgb;
					float3 UserColor2 = MaliangMapGetUserData( Input.InstanceIndex, 1 ).rgb;
					float3 UserColor = lerp( float3( 1.0f, 1.0f, 1.0f ), UserColor1, Properties.r );
					UserColor = lerp( UserColor, UserColor2, NormalRaw.b );
					Diffuse.rgb *= UserColor;
				#endif

				#ifdef LOW_SPEC_SHADERS
					float3 Normal = normalize( Input.Normal );
					float Roughness = saturate( Properties.a );
					float MicroAO = 1.0f;
				#else
					float3 NormalTS = UnpackRRxGNormal( NormalRaw );
					float3x3 TBN = Create3x3( normalize( Input.Tangent ), normalize( Input.Bitangent ), normalize( Input.Normal ) );
					float3 Normal = normalize( mul( NormalTS, TBN ) );
					float Roughness = saturate( Properties.a );
					float MicroAO;
					MaliangCoreSpecAA( Normal, NormalTS, Roughness, MicroAO );
					float BronzeMask = smoothstep( 0.34f, 0.72f, Properties.b );
					float GrooveMask = saturate( ( 1.0f - MicroAO ) * 2.2f ) * BronzeMask;
					Diffuse.rgb = lerp( Diffuse.rgb, Diffuse.rgb * float3( 0.78f, 0.89f, 0.83f ), GrooveMask * ( 0.30f * ML_CFG_BRONZE_PATINA ) );
				#endif

				float2 ColorMapCoords = Input.WorldSpacePos.xz * WorldSpaceToTerrain0To1;
				#ifdef APPLY_WINTER
					float SnowHighlight = 0.0f;
					ApplySnowMaterialMesh( Diffuse.rgb, Properties, Normal, Input.WorldSpacePos.xz, ColorMapCoords, SnowHighlight, 2.0f );
					Roughness = saturate( max( Roughness, Properties.a ) );
				#endif

				float FogOfWarAlphaValue = PdxTex2D( FogOfWarAlpha, ColorMapCoords ).r;

				#ifdef MESH_COLOR_OVERLAY
					float3 BorderColor = vec3( 0.0f );
					float BorderPostLightingBlend = 0.0f;
					if ( _HasMapBuildingColorOverlayEnabled == 1 )
					{
						float BorderPreLightingBlend;
						float DivergentRites = SampleProvinceDivergentRitesEffectMask( ColorMapCoords );
						GetBorderColorAndBlendGame( Input.WorldSpacePos.xz, Diffuse.rgb, BorderColor, BorderPreLightingBlend, BorderPostLightingBlend, DivergentRites );
						BorderColor *= 1.0f - MaliangMapColorOverlayBright;
						BorderPreLightingBlend *= MaliangMapColorOverlayStrength;
						BorderPostLightingBlend *= MaliangMapColorOverlayStrength;
						LerpBorderColorWithFogOfWarAlphaValue( Diffuse.rgb, FogOfWarAlphaValue, BorderColor, BorderPreLightingBlend );
					}
				#endif

				SMaterialProperties MaterialProps = GetMaterialProperties( Diffuse.rgb, Normal, Roughness, Properties.g, Properties.b );

				#ifdef LOW_SPEC_SHADERS
					SLightingProperties LightingProps = GetSunLightingProperties( Input.WorldSpacePos, 1.0f );
					float3 Color = CalculateMapObjectsSunLightingLowSpec( MaterialProps, LightingProps );
				#else
					SLightingProperties LightingProps = GetSunLightingProperties( Input.WorldSpacePos, ShadowTexture );
					LightingProps._LightIntensity *= lerp( 0.35f, 1.0f, FogOfWarAlphaValue );
					LightingProps._CubemapIntensity *= lerp( 0.25f, 1.0f, FogOfWarAlphaValue );
					float3 Color = CalculateSunLighting( MaterialProps, LightingProps, EnvironmentMap );
					Color *= lerp( 1.0f, MicroAO, 0.45f );
				#endif

				Color = MaliangCoreToneGuard( Color, ML_CFG_TONEGUARD_KNEE + 0.12f, ML_CFG_TONEGUARD_CEIL + 0.20f, 1.0f );
				Color = ApplyFogOfWar( Color, Input.WorldSpacePos, FogOfWarAlpha );
				Color = ApplyMapDistanceFogWithoutFoW( Color, Input.WorldSpacePos );

				#ifdef MESH_COLOR_OVERLAY
					Color = lerp( Color, BorderColor, BorderPostLightingBlend );
				#endif

				return float4( Color, Diffuse.a );
			}
		]]
	}
}

BlendState maliang_map_blend
{
	BlendEnable = no
}

DepthStencilState maliang_map_ds
{
	StencilEnable = yes
	FrontStencilPassOp = replace
	StencilRef = 1
}

DepthStencilState maliang_map_ds_noreplace
{
	StencilEnable = yes
}

RasterizerState maliang_map_shadow_rs
{
	DepthBias = 40000
	SlopeScaleDepthBias = 2
}

Effect maliang_map_pbr
{
	VertexShader = "VS_maliang_map"
	PixelShader = "PS_maliang_map"
	BlendState = "maliang_map_blend"
}

Effect maliang_map_pbrShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_map_shadow_rs"
}

Effect maliang_map_usercolor
{
	VertexShader = "VS_maliang_map"
	PixelShader = "PS_maliang_map"
	BlendState = "maliang_map_blend"
	Defines = { "USER_COLOR" }
}

Effect maliang_map_usercolorShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_map_shadow_rs"
}

Effect maliang_map_terrain_snap
{
	VertexShader = "VS_maliang_map"
	PixelShader = "PS_maliang_map"
	BlendState = "maliang_map_blend"
	DepthStencilState = "maliang_map_ds_noreplace"
	Defines = { "PDX_MESH_SNAP_VERTICES_TO_TERRAIN" "APPLY_WINTER" "MESH_COLOR_OVERLAY" }
}

Effect maliang_map_terrain_snapShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_map_shadow_rs"
	Defines = { "PDX_MESH_SNAP_VERTICES_TO_TERRAIN" }
}

Effect maliang_map_skinned
{
	VertexShader = "VS_maliang_map"
	PixelShader = "PS_maliang_map"
	BlendState = "maliang_map_blend"
	Defines = { "USER_COLOR" "PDX_MESH_SKINNED" }
}

Effect maliang_map_skinnedShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_map_shadow_rs"
	Defines = { "PDX_MESH_SKINNED" }
}
