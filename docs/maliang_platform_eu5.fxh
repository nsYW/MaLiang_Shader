Includes = {
	"cw/pdxmesh_blendshapes.fxh"
	"cw/pdxmesh.fxh"
	"cw/utility.fxh"
	"cw/pdxgui.fxh"
	"jomini/jomini_lighting.fxh"
	"jomini/portrait_accessory_variation.fxh"
	"jomini/portrait_decals.fxh"
	"jomini/portrait_user_data.fxh"
	"standardfuncsgfx.fxh"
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
	TextureSampler CoatOfArms
	{
		Index = 12
		MagFilter = "Linear"
		MinFilter = "Linear"
		MipFilter = "Linear"
		SampleModeU = "Wrap"
		SampleModeV = "Wrap"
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

VertexStruct LightDirT
{
	float3 vDirection : COMMENT;
	uint   Type       : COMMENT;
};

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
	uint   InstanceIndex : TEXCOORD7;
};

ConstantBuffer( 5 )
{
	float4 vPaletteColorSkin;
	float4 vPaletteColorEyes;
	float4 vPaletteColorHair;
	float4 vSkinPropertyMult;
	float4 vEyesPropertyMult;
	float4 vHairPropertyMult;

	float4    Light_Color_Falloff[3];
	float4    Light_Position_Radius[3];
	LightDirT Light_Direction_Type[3];
	float4    Light_InnerCone_OuterCone_AffectedByShadows[3];

	int    DecalCount;
	int    PreSkinColorDecalCount;
	int    TotalDecalCount;
	int    _;

	float4 PatternColorOverrides[16];
	float  HasDiffuseMapOverride;
	float  HasNormalMapOverride;
	float  HasPropertiesMapOverride;
	float  _2;
	float4 vCoaOffsetAndScale;
};

Code
[[
	#ifndef MALIANG_PLATFORM_INCLUDED
	#define MALIANG_PLATFORM_INCLUDED 1
	#define MALIANG_ENGINE_EU5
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
		return Light_Direction_Type[i].vDirection;
	}

	float MaliangGetPortraitLightType( int i )
	{
		return float( Light_Direction_Type[i].Type );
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
