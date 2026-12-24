Includes = {
	"cw/pdxmesh.fxh"
	"cw/pdxmesh_buffers.fxh"
	"cw/terrain.fxh"
	"cw/utility.fxh"
	"cw/shadow.fxh"
	"cw/camera.fxh"
	"cw/heightmap.fxh"
	"jomini/jomini_lighting.fxh"
	"jomini/jomini_mapobject.fxh"
	"jomini/jomini_province_overlays.fxh"
	"dynamic_masks.fxh"
	"pdxmesh_functions.fxh"
	"sharedconstants.fxh"
	"fog_of_war.fxh"
	"distance_fog.fxh"
	"coloroverlay.fxh"
	"ssao_struct.fxh"
	"seasons.fxh"
	"maliang/maliang_cfg_pbr.fxh"
	"maliang/maliang_vanilla_core.fxh"
}

PixelShader =
{
	TextureSampler DiffuseMap
	{
		Ref = PdxTexture0
		MagFilter = "Linear"
		MinFilter = "Linear"
		MipFilter = "Linear"
		SampleModeU = "Wrap"
		SampleModeV = "Wrap"
	}
	TextureSampler PropertiesMap
	{
		Ref = PdxTexture1
		MagFilter = "Linear"
		MinFilter = "Linear"
		MipFilter = "Linear"
		SampleModeU = "Wrap"
		SampleModeV = "Wrap"
	}
	TextureSampler NormalMap
	{
		Ref = PdxTexture2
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
	BufferTexture CountryUnitColorBuffer01
	{
		Ref = CountryUnitColors01
		type = float4
	}
	BufferTexture CountryUnitColorBuffer02
	{
		Ref = CountryUnitColors02
		type = float4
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
				#ifdef PDX_MESH_SNAP_VERTICES_TO_TERRAIN
					Out.Normal = SimpleRotateNormalToTerrain( Out.Normal, Out.WorldSpacePos.xz );
				#endif
				return Out;
			}
		]]
	}

	MainCode VS_maliang_map_shadow
	{
		Input = "VS_INPUT_PDXMESHSTANDARD"
		Output = "VS_OUTPUT_PDXMESHSHADOWSTANDARD"
		Code
		[[
			PDX_MAIN
			{
				return PdxMeshVertexShaderShadowStandard( Input );
			}
		]]
	}
}

PixelShader =
{
	MainCode PS_maliang_map
	{
		Input = "VS_OUTPUT_MALIANG_MAP"
		Output = "PS_COLOR_SSAO"
		Code
		[[
			PDX_MAIN
			{
				PS_COLOR_SSAO Out;
				float2 UV0 = Input.UV0;
				float2 MapCoords = Input.WorldSpacePos.xz * _WorldSpaceToTerrain0To1;
				float2 ProvinceCoords = Input.WorldSpacePos.xz / _ProvinceMapSize;

				float4 Diffuse = PdxTex2D( DiffuseMap, UV0 );
				float4 Properties = PdxTex2D( PropertiesMap, UV0 );
				float4 NormalRaw = PdxTex2D( NormalMap, UV0 );
				Diffuse.a = PdxMeshApplyOpacity( Diffuse.a, Input.Position.xy, PdxMeshGetOpacity( Input.InstanceIndex ) );

				#ifdef USER_COLOR
					SStandardMeshUserData UserData = GetStandardMeshUserData( Input.InstanceIndex );
					int CountryIndex = ( UserData._CountryIndex >= 0 ) ? UserData._CountryIndex : SampleCountryIndex( MapCoords );
					float3 CountryCol1 = ToLinear( PdxReadBuffer4( CountryUnitColorBuffer01, CountryIndex ).rgb );
					float3 CountryCol2 = ToLinear( PdxReadBuffer4( CountryUnitColorBuffer02, CountryIndex ).rgb );
					Diffuse.rgb = lerp( Diffuse.rgb, Diffuse.rgb * CountryCol1, Properties.r );
					Diffuse.rgb = lerp( Diffuse.rgb, Diffuse.rgb * CountryCol2, NormalRaw.b );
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
					ApplySeasonsMesh( Diffuse, Properties, Normal, Input.WorldSpacePos, MapCoords, 0.0f );
					Roughness = saturate( max( Roughness, Properties.a ) );
				#endif

				float3 ColorOverlay = vec3( 0.0f );
				float PreLightingBlend = 0.0f;
				float PostLightingBlend = 0.0f;
				#ifdef MESH_COLOR_OVERLAY
					GameProvinceOverlayAndBlend( ProvinceCoords, Input.WorldSpacePos, ColorOverlay, PreLightingBlend, PostLightingBlend );
					Diffuse.rgb = ApplyColorOverlay( Diffuse.rgb, ColorOverlay, PreLightingBlend );
				#endif

				Roughness = ScaleRoughnessByDistance( Roughness, Input.WorldSpacePos );
				SMaterialProperties MaterialProps = GetMaterialProperties( Diffuse.rgb, Normal, Roughness, Properties.g, Properties.b );
				SLightingProperties LightingProps = GetSunLightingProperties( Input.WorldSpacePos, ShadowMap );
				float3 Color = CalculateSunLighting( MaterialProps, LightingProps, EnvironmentMap );
				#ifndef SINGLESUN
					SLightingProperties SecondLightingProps = GetSecondSunLightingProperties( Input.WorldSpacePos, LightingProps._ShadowTerm );
					Color += CalculateSecondSunLighting( MaterialProps, SecondLightingProps );
				#endif
				Color *= lerp( 1.0f, MicroAO, 0.45f );
				Color = MaliangCoreToneGuard( Color, ML_CFG_TONEGUARD_KNEE + 0.12f, ML_CFG_TONEGUARD_CEIL + 0.20f, 1.0f );

				#ifdef MESH_COLOR_OVERLAY
					Color = ApplyColorOverlay( Color, ColorOverlay, PostLightingBlend );
				#endif

				if ( _FlatmapLerp < 1.0f )
				{
					float3 Unfogged = Color;
					Color = ApplyFogOfWar( Color, Input.WorldSpacePos );
					Color = GameApplyDistanceFog( Color, Input.WorldSpacePos );
					Color = lerp( Color, Unfogged, _FlatmapLerp );
				}
				Color = ApplyHighlight( Color, ProvinceCoords );

				Out.Color = float4( Color, Diffuse.a );
				float SSAOFogFade = saturate( 1.0f - GameCalculateDistanceFogFactor( Input.WorldSpacePos ) );
				float3 SSAOCol = _SSAOColorMesh.rgb + PostLightingBlend;
				Out.SSAOColor = float4( saturate( SSAOCol ), Diffuse.a * SSAOFogFade );
				return Out;
			}
		]]
	}

	MainCode PS_maliang_map_shadow
	{
		Input = "VS_OUTPUT_PDXMESHSHADOWSTANDARD"
		Output = "void"
		Code
		[[
			PDX_MAIN
			{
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
	VertexShader = "VS_maliang_map_shadow"
	PixelShader = "PS_maliang_map_shadow"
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
	VertexShader = "VS_maliang_map_shadow"
	PixelShader = "PS_maliang_map_shadow"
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
	VertexShader = "VS_maliang_map_shadow"
	PixelShader = "PS_maliang_map_shadow"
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
	VertexShader = "VS_maliang_map_shadow"
	PixelShader = "PS_maliang_map_shadow"
	RasterizerState = "maliang_map_shadow_rs"
	Defines = { "PDX_MESH_SKINNED" }
}
