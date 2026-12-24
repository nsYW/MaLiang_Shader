Includes = {
	"cw/pdxmesh_blendshapes.fxh"
	"cw/pdxmesh.fxh"
	"cw/utility.fxh"
	"cw/pdxgui.fxh"
	"jomini/jomini_lighting.fxh"
	"jomini/portrait_accessory_variation.fxh"
	"jomini/portrait_coa.fxh"
	"jomini/portrait_decals.fxh"
	"jomini/portrait_user_data.fxh"
	"jomini/shader_utility.fxh"
}

VertexShader =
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
	TextureSampler DiffuseMapOverride
	{
		Index = 9
		MagFilter = "Linear"
		MinFilter = "Linear"
		MipFilter = "Linear"
		SampleModeU = "Wrap"
		SampleModeV = "Wrap"
	}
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
	TextureSampler SSAOColorMap
	{
		Index = 3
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
	TextureSampler DiffuseMapOverride
	{
		Index = 9
		MagFilter = "Linear"
		MinFilter = "Linear"
		MipFilter = "Linear"
		SampleModeU = "Wrap"
		SampleModeV = "Wrap"
	}
	TextureSampler NormalMapOverride
	{
		Index = 10
		MagFilter = "Linear"
		MinFilter = "Linear"
		MipFilter = "Linear"
		SampleModeU = "Wrap"
		SampleModeV = "Wrap"
	}
	TextureSampler PropertiesMapOverride
	{
		Index = 11
		MagFilter = "Linear"
		MinFilter = "Linear"
		MipFilter = "Linear"
		SampleModeU = "Wrap"
		SampleModeV = "Wrap"
	}
	TextureSampler CoaTexture
	{
		Index = 12
		MagFilter = "Linear"
		MinFilter = "Linear"
		MipFilter = "Linear"
		SampleModeU = "Clamp"
		SampleModeV = "Clamp"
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
	TextureSampler MaliangNoiseLUT
	{
		Index = 14
		MagFilter = "Linear"
		MinFilter = "Linear"
		MipFilter = "Linear"
		SampleModeU = "Wrap"
		SampleModeV = "Wrap"
		File = "gfx/FX/maliang_noise_lut.dds"
		srgb = no
	}
	TextureSampler MaliangOpticsLUT
	{
		Index = 15
		MagFilter = "Linear"
		MinFilter = "Linear"
		MipFilter = "Point"
		SampleModeU = "Clamp"
		SampleModeV = "Clamp"
		File = "gfx/FX/maliang_optics_lut.dds"
		srgb = no
	}

	VertexStruct PS_MALIANG_OUT
	{
		float4 Color     : PDX_COLOR0;
		float4 SSAOColor : PDX_COLOR1;
	};

	VertexStruct PS_MALIANG_SELECTION
	{
		uint Identifier : PDX_COLOR;
	};
}

VertexStruct VS_OUTPUT_MALIANG
{
	float4 Position      : PDX_POSITION;
	float3 Normal        : TEXCOORD0;
	float3 Tangent       : TEXCOORD1;
	float3 Bitangent     : TEXCOORD2;
	float2 UV0           : TEXCOORD3;
	float2 UV1           : TEXCOORD4;
	float2 UV2           : TEXCOORD5;
	float3 WorldSpacePos : TEXCOORD6;
	uint   InstanceIndex : TEXCOORD7;
};

VertexStruct VS_OUTPUT_PDXMESHPORTRAIT
{
	float4 Position      : PDX_POSITION;
	float3 Normal        : TEXCOORD0;
	float3 Tangent       : TEXCOORD1;
	float3 Bitangent     : TEXCOORD2;
	float2 UV0           : TEXCOORD3;
	float2 UV1           : TEXCOORD4;
	float2 UV2           : TEXCOORD5;
	float3 WorldSpacePos : TEXCOORD6;
	float4 ShadowProj    : TEXCOORD7;
	uint   InstanceIndex : TEXCOORD8;
};

ConstantBuffer( 5 )
{
	float4 vPaletteColorSkin;
	float4 vPaletteColorEyes;
	float4 vPaletteColorHair;
	float4 vSkinPropertyMult;
	float4 vEyesPropertyMult;
	float4 vHairPropertyMult;

	float4 Light_Color_Falloff[3];
	float4 Light_Position_Radius[3];
	float4 Light_Direction_Type[3];
	float4 Light_InnerCone_OuterCone_AffectedByShadows[3];

	int    DecalCount;
	int    PreSkinColorDecalCount;
	int    TotalDecalCount;
	int    _;

	float4 PatternColorOverrides[64];
	float4 CoaColor1;
	float4 CoaColor2;
	float4 CoaColor3;
	float4 CoaOffsetAndScale;
	float  HasDiffuseMapOverride;
	float  HasNormalMapOverride;
	float  HasPropertiesMapOverride;
};
ConstantBuffer( SceneLightConstants )
{
	float4 CourtLight_Color_Intensity[20];
	float4 CourtLight_Position_Radius[20];
	float4 CourtLight_Direction_Type[20];
	float4 CourtLight_InnerCone_OuterCone_ShadowToUse[20];
	int    CourtCurrentLightCount;
	float  CourtEmissiveStrength;
	float  CourtGemCubeStrength;
	float  CourtSecondaryShadowStrength;
	float  CourtShadowDepthFactor;
	float  CourtPad1;
	float  CourtPad2;
	float  CourtPad3;
};

ConstantBuffer( SceneShadowConstants )
{
	float4x4 CourtShadowMatrices[4];
	float4   CourtShadowProjType[4];
	float4   CourtShadowAtlas[24];
	float4   CourtShadowFade;
	uint     CourtNumShadows;
	int      CourtShadowPad2;
	int      CourtShadowPad3;
	int      CourtShadowPad4;
};

Code
[[
	#ifndef MALIANG_PLATFORM_INCLUDED
	#define MALIANG_PLATFORM_INCLUDED 1
	float MaliangTime()
	{
		#if defined( MALIANG_ENGINE_VIC3 )
			return GlobalTime;
		#elif defined( MALIANG_ENGINE_EU5 )
			return _GCGlobalTime;
		#else
			return GuiTime;
		#endif
	}

	float3 MaliangGetPortraitLightDir( int i )
	{
		return Light_Direction_Type[i].xyz;
	}

	float MaliangGetPortraitLightType( int i )
	{
		return Light_Direction_Type[i].w;
	}

	float3 MaliangGetHairPalette()
	{
		return vPaletteColorHair.rgb;
	}

	float4 MaliangGetHairPropMult()
	{
		return vHairPropertyMult;
	}

	float3 MaliangGetSkinPalette()
	{
		return vPaletteColorSkin.rgb;
	}

	float3 MaliangGetEyePalette()
	{
		return vPaletteColorEyes.rgb;
	}
	#endif
]]

PixelShader =
{
	Code
	[[
		PS_MALIANG_OUT MaliangPackOutput( float4 Color, float4 SsaoColor )
		{
			PS_MALIANG_OUT Out;
			Out.Color = Color;
			Out.SSAOColor = SsaoColor;
			return Out;
		}

		float4 MaliangGetUserData( uint InstanceIndex, int DataOffset )
		{
			return Data[ InstanceIndex + PDXMESH_USER_DATA_OFFSET + DataOffset ];
		}

		float MaliangApplyOpacity( float Alpha, float2 NoiseCoord, uint InstanceIndex )
		{
			float Opacity = PdxMeshGetOpacity( InstanceIndex );
			return PdxMeshApplyOpacity( Alpha, NoiseCoord, Opacity );
		}
		#if defined( MALIANG_COURT_PBR ) && !defined( MALIANG_ENGINE_VIC3 ) && !defined( MALIANG_ENGINE_EU5 )
			float MaliangSampleCourtAtlasPCF( float2 UV, float Depth, float4 OffScale )
			{
				float bias = 0.0008f;
				float2 stepUV = float2( 0.00065f, 0.00065f );
				float s0 = PdxTex2DCmpLod0( ShadowTexture, saturate( UV + float2( -stepUV.x, -stepUV.y ) ) * OffScale.zw + OffScale.xy, Depth - bias );
				float s1 = PdxTex2DCmpLod0( ShadowTexture, saturate( UV + float2(  stepUV.x, -stepUV.y ) ) * OffScale.zw + OffScale.xy, Depth - bias );
				float s2 = PdxTex2DCmpLod0( ShadowTexture, saturate( UV + float2( -stepUV.x,  stepUV.y ) ) * OffScale.zw + OffScale.xy, Depth - bias );
				float s3 = PdxTex2DCmpLod0( ShadowTexture, saturate( UV + float2(  stepUV.x,  stepUV.y ) ) * OffScale.zw + OffScale.xy, Depth - bias );
				return ( s0 + s1 + s2 + s3 ) * 0.25f;
			}

			float MaliangCalcCourtShadow( float3 WorldSpacePos, float3 LightPos, int ShadowIdx )
			{
				if ( ShadowIdx < 0 || ShadowIdx >= 4 || uint( ShadowIdx ) >= CourtNumShadows )
				{
					return 1.0f;
				}
				float depthFactor = ( CourtShadowFade[ShadowIdx] < 0.0f ) ? max( CourtShadowDepthFactor, 0.01f ) : CourtShadowFade[ShadowIdx];
				if ( CourtShadowProjType[ShadowIdx].z > 0.5f )
				{
					float3 lp = WorldSpacePos - LightPos;
					float3 ap = abs( lp );
					int faceIdx = 0;
					float2 uv = float2( 0.5f, 0.5f );
					if ( ap.z >= ap.x && ap.z >= ap.y )
					{
						faceIdx = ( lp.z < 0.0f ) ? 5 : 4;
						uv = float2( ( lp.z < 0.0f ) ? -lp.x : lp.x, -lp.y ) * ( 0.5f / max( ap.z, 1e-4f ) ) + 0.5f;
					}
					else if ( ap.y >= ap.x )
					{
						faceIdx = ( lp.y < 0.0f ) ? 3 : 2;
						uv = float2( lp.x, ( lp.y < 0.0f ) ? -lp.z : lp.z ) * ( 0.5f / max( ap.y, 1e-4f ) ) + 0.5f;
					}
					else
					{
						faceIdx = ( lp.x < 0.0f ) ? 1 : 0;
						uv = float2( ( lp.x < 0.0f ) ? lp.z : -lp.z, -lp.y ) * ( 0.5f / max( ap.x, 1e-4f ) ) + 0.5f;
					}
					float maxZ = max( ap.x, max( ap.y, max( ap.z, 1e-4f ) ) );
					float depth = CourtShadowProjType[ShadowIdx].x + CourtShadowProjType[ShadowIdx].y / maxZ;
					float sh = MaliangSampleCourtAtlasPCF( uv, depth, CourtShadowAtlas[ShadowIdx * 6 + faceIdx] );
					float fade = saturate( ( 1.0f - depth ) * depthFactor );
					return lerp( 1.0f, sh, fade );
				}
				float4 sp = mul( CourtShadowMatrices[ShadowIdx], float4( WorldSpacePos, 1.0f ) );
				sp.xyz /= max( abs( sp.w ), 1e-5f );
				float sh2 = MaliangSampleCourtAtlasPCF( sp.xy, sp.z, CourtShadowAtlas[ShadowIdx * 6] );
				float3 ff = saturate( float3( ( 1.0f - abs( 0.5f - sp.xy ) * 2.0f ) * 32.0f, ( 1.0f - sp.z ) * depthFactor ) );
				return lerp( 1.0f, sh2, min( ff.x, min( ff.y, ff.z ) ) );
			}
		#endif

		#if defined( VARIATIONS_ENABLED ) || defined( COA_ENABLED )
			VS_OUTPUT_PDXMESHPORTRAIT MaliangToPortraitVS( VS_OUTPUT_MALIANG In )
			{
				VS_OUTPUT_PDXMESHPORTRAIT Out;
				Out.Position = In.Position;
				Out.Normal = In.Normal;
				Out.Tangent = In.Tangent;
				Out.Bitangent = In.Bitangent;
				Out.UV0 = In.UV0;
				Out.UV1 = In.UV1;
				Out.UV2 = In.UV2;
				Out.WorldSpacePos = In.WorldSpacePos;
				#if !defined( MALIANG_ENGINE_VIC3 ) && !defined( MALIANG_ENGINE_EU5 )
					Out.ShadowProj = vec4( 0.0f );
				#endif
				Out.InstanceIndex = In.InstanceIndex;
				return Out;
			}
		#endif

		#if defined( MALIANG_SKIN ) || defined( MALIANG_EYE ) || defined( MALIANG_HAIR ) || defined( MALIANG_HAIR_OPAQUE )
			float3 MaliangColorMaskBlend( float3 DiffuseColor, float3 PaletteColor, uint InstanceIndex, float ColorMaskStrength )
			{
				if ( ColorMaskStrength <= 0.0001f )
				{
					return DiffuseColor;
				}
				float2 Interval = GetColorMaskRemapInterval( InstanceIndex );
				float LerpTarget = ( Interval.y > Interval.x + 1e-4f )
					? ( Interval.x + saturate( ColorMaskStrength ) * ( Interval.y - Interval.x ) )
					: saturate( ColorMaskStrength );
				return lerp( DiffuseColor, DiffuseColor * PaletteColor, saturate( LerpTarget ) );
			}
		#endif
	]]
}
