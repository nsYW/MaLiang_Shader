Includes = {
	"flatmap_lerp.fxh"
	"pdxmesh_base.fxh"
	"cw/terrain.fxh"
	"terrain.fxh"
	"winter.fxh"
	"dynamic_masks.fxh"
	"jomini/jomini_mapobject.fxh"
	"maliang/maliang_cfg_pbr.fxh"
	"maliang/maliang_vanilla_core.fxh"
}

PixelShader =
{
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
	TextureSampler ClimateMap
	{
		Ref = ClimateMap
		MagFilter = "Linear"
		MinFilter = "Linear"
		MipFilter = "Linear"
		SampleModeU = "Wrap"
		SampleModeV = "Wrap"
	}

	MainCode PS_maliang_map
	{
		Input = "VS_OUTPUT"
		Output = "PS_OUTPUT"
		Code
		[[
			PDX_MAIN
			{
				float2 UV0 = Input.UV0;
				float4 Diffuse = PdxTex2D( DiffuseMap, UV0 );
				float4 Properties = PdxTex2D( PropertiesMap, UV0 );
				float4 NormalRaw = PdxTex2D( NormalMap, UV0 );

				float Alpha = PdxMeshApplyOpacity( Diffuse.a, Input.Position.xy, GetOpacity( Input.InstanceIndex ) );

				#ifdef USER_COLOR
					float4 UserColor = GetUserData( Input.InstanceIndex, 0 );
					Diffuse.rgb = lerp( Diffuse.rgb, Overlay( Diffuse.rgb, UserColor.rgb ), saturate( Properties.r ) );
				#endif

				float3 NormalTS = UnpackRRxGNormal( NormalRaw );
				float3x3 TBN = Create3x3( normalize( Input.Tangent ), normalize( Input.Bitangent ), normalize( Input.Normal ) );
				float3 Normal = normalize( mul( NormalTS, TBN ) );
				float Roughness = saturate( Properties.a );
				float MicroAO;
				MaliangCoreSpecAA( Normal, NormalTS, Roughness, MicroAO );
				float BronzeMask = smoothstep( 0.34f, 0.72f, Properties.b );
				float GrooveMask = saturate( ( 1.0f - MicroAO ) * 2.2f ) * BronzeMask;
				Diffuse.rgb = lerp( Diffuse.rgb, Diffuse.rgb * float3( 0.78f, 0.89f, 0.83f ), GrooveMask * ( 0.30f * ML_CFG_BRONZE_PATINA ) );

				#ifdef APPLY_WINTER
					ApplySnowMeshWithAmount( Diffuse.rgb, Normal, Properties, Input.WorldSpacePos, ClimateMap, 2.0f );
					Roughness = saturate( max( Roughness, Properties.a ) );
				#endif

				SMaterialProperties MaterialProps = GetMaterialProperties( Diffuse.rgb, Normal, Roughness, Properties.g, Properties.b );
				SLightingProperties LightingProps = GetSunLightingProperties( Input.WorldSpacePos, ShadowMap );
				float3 Color = CalculateSunLighting( MaterialProps, LightingProps, EnvironmentMap );
				ApplySpecularBackLight( Color, MaterialProps, LightingProps );
				Color *= lerp( 1.0f, MicroAO, 0.45f );
				Color = MaliangCoreToneGuard( Color, ML_CFG_TONEGUARD_KNEE + 0.12f, ML_CFG_TONEGUARD_CEIL + 0.20f, 1.0f );

				float flatLerp = saturate( GetFlatMapLerp() );
				if ( flatLerp < 0.995f )
				{
					float3 Unfogged = Color;
					Color = ApplyFogOfWar( Color, Input.WorldSpacePos, FogOfWarAlpha );
					Color = ApplyDistanceFog( Color, Input.WorldSpacePos );
					Color = lerp( Color, Unfogged, flatLerp );
				}

				return PS_Return( Color, Alpha, MaterialProps );
			}
		]]
	}
}

BlendState maliang_map_blend
{
	BlendEnable = no
}

DepthStencilState maliang_map_ds_noreplace
{
	StencilEnable = yes
}

RasterizerState maliang_map_shadow_rs
{
	DepthBias = 500
	SlopeScaleDepthBias = 2
}

Effect maliang_map_pbr
{
	VertexShader = "VS_standard"
	PixelShader = "PS_maliang_map"
	BlendState = "maliang_map_blend"
}

Effect maliang_map_pbrShadow
{
	VertexShader = "VS_standard_shadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_map_shadow_rs"
}

Effect maliang_map_usercolor
{
	VertexShader = "VS_standard"
	PixelShader = "PS_maliang_map"
	BlendState = "maliang_map_blend"
	Defines = { "USER_COLOR" }
}

Effect maliang_map_usercolorShadow
{
	VertexShader = "VS_standard_shadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_map_shadow_rs"
}

Effect maliang_map_terrain_snap
{
	VertexShader = "VS_standard"
	PixelShader = "PS_maliang_map"
	BlendState = "maliang_map_blend"
	DepthStencilState = "maliang_map_ds_noreplace"
	Defines = { "PDX_MESH_SNAP_VERTICES_TO_TERRAIN" "APPLY_WINTER" }
}

Effect maliang_map_terrain_snapShadow
{
	VertexShader = "VS_standard_shadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_map_shadow_rs"
	Defines = { "PDX_MESH_SNAP_VERTICES_TO_TERRAIN" }
}

Effect maliang_map_skinned
{
	VertexShader = "VS_standard"
	PixelShader = "PS_maliang_map"
	BlendState = "maliang_map_blend"
	Defines = { "USER_COLOR" "PDX_MESH_SKINNED" }
}

Effect maliang_map_skinnedShadow
{
	VertexShader = "VS_standard_shadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_map_shadow_rs"
	Defines = { "PDX_MESH_SKINNED" }
}
