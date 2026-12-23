Includes = {
	"cw/pdxgui.fxh"
	"cw/pdxgui_sprite.fxh"
	"maliang/maliang_user_config.fxh"
}

VertexStruct VS_OUTPUT_PORTRAIT
{
	float4 Position		: PDX_POSITION;
	float2 UV0			: TEXCOORD0;
	float2 UV1			: TEXCOORD1;
	float4 Color		: COLOR;
	float  Lod			: TEXCOORD2;
};

ConstantBuffer( 2 )
{
	float2	WidgetPos;
	float2	WidgetSize;
	float3	HighlightColor;
	float	PopOutThreshold;
	float2	PortraitUVOffset;
	float2	PortraitUVScale;
	float2	PortraitTextureSize;
	float	IsGrayscale;
}

VertexShader =
{
	MainCode VertexShader
	{
		Input = "VS_INPUT_PDX_GUI"
		Output = "VS_OUTPUT_PORTRAIT"
		Code
		[[
			PDX_MAIN
			{
				VS_OUTPUT_PORTRAIT Out;
				float2 PixelPos = WidgetLeftTop + Input.LeftTop_WidthHeight.xy + Input.Position * Input.LeftTop_WidthHeight.zw;
				Out.Position = PixelToScreenSpace( PixelPos );
				Out.UV0 = Input.UVLeftTop_WidthHeight.xy + Input.Position * Input.UVLeftTop_WidthHeight.zw;
				Out.UV1 = ( PixelPos - WidgetPos ) / WidgetSize;
				Out.Color = Input.Color;

				float2 SizeRatio = PortraitTextureSize / WidgetSize;
				Out.Lod = floor( log2( min( SizeRatio.x, SizeRatio.y ) ) );

				return Out;
			}
		]]
	}
}

PixelShader =
{
	TextureSampler Frame
	{
		Index = 0
		MagFilter = "Linear"
		MinFilter = "Linear"
		MipFilter = "Linear"
		SampleModeU = "Clamp"
		SampleModeV = "Clamp"
	}

	TextureSampler Mask
	{
		Index = 1
		MagFilter = "Linear"
		MinFilter = "Linear"
		MipFilter = "Linear"
		SampleModeU = "Clamp"
		SampleModeV = "Clamp"
	}

	TextureSampler Portrait
	{
		Index = 2
		MagFilter = "Linear"
		MinFilter = "Linear"
		MipFilter = "Linear"
		SampleModeU = "Clamp"
		SampleModeV = "Clamp"
	}

	TextureSampler Background
	{
		Index = 3
		MagFilter = "Linear"
		MinFilter = "Linear"
		MipFilter = "Linear"
		SampleModeU = "Clamp"
		SampleModeV = "Clamp"
	}

	MainCode PixelShader
	{
		Input = "VS_OUTPUT_PORTRAIT"
		Output = "PDX_COLOR"
		Code
		[[
			float4 BlendColor( in float4 Back, in float4 Front )
			{
				float4 Color;
				Color.rgb = Front.rgb * Front.a + Back.rgb * Back.a * ( 1.0f - Front.a );
				Color.a = Front.a + Back.a * ( 1.0f - Front.a );
				Color.rgb /= Color.a;
				return Color;
			}

			float4 BlendColorPreMultiplied( in float4 Back, in float4 Front )
			{
				return Front + Back * ( 1.0f - Front.a );
			}

			float3 MaliangExtractChromaGlow( float4 Tap, float Thresh, float SatBoost, float ChromaGate )
			{
				float3 rgb = max( Tap.rgb, vec3( 0.0f ) );
				float peak = max( rgb.r, max( rgb.g, rgb.b ) );
				float valley = min( rgb.r, min( rgb.g, rgb.b ) );
				float chroma = peak - valley;
				float lum = dot( rgb, float3( 0.2126f, 0.7152f, 0.0722f ) );
				float hot = smoothstep( Thresh, min( Thresh + 0.24f, 1.02f ), peak );
				float cGate = lerp( 1.0f, smoothstep( 0.06f, 0.28f, chroma ), ChromaGate );
				float ultraHot = smoothstep( 0.94f, 1.00f, peak ) * 0.35f;
				float gate = saturate( hot * max( cGate, ultraHot ) ) * smoothstep( 0.02f, 0.16f, Tap.a );
				float3 satRGB = max( lerp( vec3( lum ), rgb, SatBoost ), vec3( 0.0f ) );
				float sp = max( max( satRGB.r, max( satRGB.g, satRGB.b ) ), 0.001f );
				float3 vivid = lerp( satRGB, satRGB * ( peak / sp ), 0.58f );
				return vivid * gate;
			}

			float3 MaliangSampleBloomTap( float2 UV, float LodVal, float Thresh, float SatBoost, float ChromaGate )
			{
				float inBounds = step( 0.004f, UV.x ) * step( UV.x, 0.996f ) * step( 0.004f, UV.y ) * step( UV.y, 0.996f );
				if ( inBounds < 0.5f )
				{
					return vec3( 0.0f );
				}
				return MaliangExtractChromaGlow( PdxTex2DLod( Portrait, UV, LodVal ), Thresh, SatBoost, ChromaGate );
			}

			float3 MaliangComputePortraitChromaBloom( float2 PUV, float BaseLod )
			{
				float Str = max( ML_CFG_BLOOM_STRENGTH, 0.0f );
				if ( Str < 0.01f )
				{
					return vec3( 0.0f );
				}
				float Thresh = clamp( ML_CFG_BLOOM_THRESHOLD, 0.25f, 0.96f );
				float SatB = max( ML_CFG_BLOOM_SATURATION, 1.0f );
				float CGate = saturate( ML_CFG_BLOOM_CHROMA_GATE );
				float2 InvSz = 1.0f / max( PortraitTextureSize, float2( 256.0f, 256.0f ) );
				float Rad = max( ML_CFG_BLOOM_RADIUS, 0.20f );

				float L1 = max( BaseLod, 0.0f ) + 1.6f;
				float L2 = max( BaseLod, 0.0f ) + 3.2f;
				float2 O1 = InvSz * ( 4.2f * Rad );
				float2 O2 = InvSz * ( 15.0f * Rad );

				float3 Inner = (
					MaliangSampleBloomTap( PUV + float2(  O1.x,  O1.y ), L1, Thresh, SatB, CGate ) +
					MaliangSampleBloomTap( PUV + float2( -O1.x,  O1.y ), L1, Thresh, SatB, CGate ) +
					MaliangSampleBloomTap( PUV + float2(  O1.x, -O1.y ), L1, Thresh, SatB, CGate ) +
					MaliangSampleBloomTap( PUV + float2( -O1.x, -O1.y ), L1, Thresh, SatB, CGate )
				) * 0.25f;

				float3 Wide = (
					MaliangSampleBloomTap( PUV + float2(  O2.x, 0.0f ), L2, Thresh, SatB, CGate ) +
					MaliangSampleBloomTap( PUV + float2( -O2.x, 0.0f ), L2, Thresh, SatB, CGate ) +
					MaliangSampleBloomTap( PUV + float2( 0.0f,  O2.y ), L2, Thresh, SatB, CGate ) +
					MaliangSampleBloomTap( PUV + float2( 0.0f, -O2.y ), L2, Thresh, SatB, CGate )
				) * 0.25f;

				float3 BloomSum = Inner * 0.56f + Wide * 0.44f;

				float Anam = saturate( ML_CFG_BLOOM_ANAMORPHIC );
				if ( Anam > 0.01f )
				{
					float LA = max( BaseLod, 0.0f ) + 2.4f;
					float ax1 = InvSz.x * ( 18.0f * Rad );
					float3 Streak = (
						MaliangSampleBloomTap( PUV + float2(  ax1, 0.0f ), LA, Thresh, SatB, CGate ) +
						MaliangSampleBloomTap( PUV + float2( -ax1, 0.0f ), LA, Thresh, SatB, CGate )
					) * 0.46f;
					BloomSum += Streak * Anam;
				}
				return BloomSum * Str;
			}

			PDX_MAIN
			{
				float2 PortraitUV = Input.UV1;
				PortraitUV /= PortraitUVScale;
				PortraitUV -= PortraitUVOffset / PortraitUVScale;

				float4 vPortrait   = PdxTex2DLod( Portrait, PortraitUV, Input.Lod );
				float4 vBackground = PdxTex2DLod0( Background, Input.UV1 );
				float  vMask       = PdxTex2DLod0( Mask, Input.UV1 ).a;

				float4 vFrame = SampleImageSprite( Frame, Input.UV0 );

				float3 ChromaBloom = MaliangComputePortraitChromaBloom( PortraitUV, Input.Lod );

				float4 vColor;
				vColor.rgb = vBackground.rgb * vMask;
				vColor.a = vBackground.a * vMask;

				if ( Input.UV1.y < PopOutThreshold )
				{
					vColor = BlendColorPreMultiplied( vColor, vFrame );
					vColor = BlendColorPreMultiplied( vColor, vPortrait );
					float3 ScreenBloom = ChromaBloom * ( 1.0f - saturate( vColor.rgb ) * 0.52f );
					vColor.rgb += ScreenBloom * saturate( vColor.a + 0.35f );
					vColor.a = max( vColor.a, saturate( max( ScreenBloom.r, max( ScreenBloom.g, ScreenBloom.b ) ) * 0.65f ) );
				}
				else
				{
					vPortrait *= vMask;
					vColor = BlendColorPreMultiplied( vColor, vPortrait );
					float3 ScreenBloom = ChromaBloom * ( 1.0f - saturate( vColor.rgb ) * 0.52f ) * vMask;
					vColor.rgb += ScreenBloom;
					vColor = BlendColorPreMultiplied( vColor, vFrame );
				}
				#ifdef DISABLED
					vColor.a *= 0.35f;
					vColor.rgb = lerp( vColor.rgb, DisableColor( vColor.rgb ), 0.2f );
				#else
					if ( IsGrayscale > 0.5f )
					{
						vColor.rgb = lerp( vColor.rgb, DisableColor( vColor.rgb ), 0.8f );
						vColor.rgb *= 0.8f;
					}
				#endif

				vColor *= Input.Color;
				#ifndef NO_HIGHLIGHT
					vColor.rgb += HighlightColor * vColor.a;
				#endif
				return vColor;
			}
		]]
	}
}

BlendState BlendState
{
	BlendEnable = yes
	SourceBlend = "SRC_ALPHA"
	DestBlend = "INV_SRC_ALPHA"
}

DepthStencilState DepthStencilState
{
	DepthEnable = no
}

Effect PdxGuiPortrait
{
	VertexShader = "VertexShader"
	PixelShader = "PixelShader"
	Defines = { "PDX_GUI_CORNERED_SPRITE_SUPPORT" }
}

Effect Up
{
	VertexShader = "VertexShader"
	PixelShader = "PixelShader"
	Defines = { "PDX_GUI_CORNERED_SPRITE_SUPPORT" }
}

Effect Over
{
	VertexShader = "VertexShader"
	PixelShader = "PixelShader"
	Defines = { "PDX_GUI_CORNERED_SPRITE_SUPPORT" }
}

Effect Down
{
	VertexShader = "VertexShader"
	PixelShader = "PixelShader"
	Defines = { "PDX_GUI_CORNERED_SPRITE_SUPPORT" }
}

Effect Disabled
{
	VertexShader = "VertexShader"
	PixelShader = "PixelShader"
	Defines = { "DISABLED" "PDX_GUI_CORNERED_SPRITE_SUPPORT" "NO_HIGHTLIGHT" }
}

Effect NoHighlightUp
{
	VertexShader = "VertexShader"
	PixelShader = "PixelShader"
	Defines = { "PDX_GUI_CORNERED_SPRITE_SUPPORT" "NO_HIGHLIGHT" }
}

Effect NoHighlightOver
{
	VertexShader = "VertexShader"
	PixelShader = "PixelShader"
	Defines = { "PDX_GUI_CORNERED_SPRITE_SUPPORT" "NO_HIGHLIGHT" }
}

Effect NoHighlightDown
{
	VertexShader = "VertexShader"
	PixelShader = "PixelShader"
	Defines = { "PDX_GUI_CORNERED_SPRITE_SUPPORT" "NO_HIGHLIGHT" }
}

Effect NoHighlightDisabled
{
	VertexShader = "VertexShader"
	PixelShader = "PixelShader"
	Defines = { "DISABLED" "PDX_GUI_CORNERED_SPRITE_SUPPORT" "NO_HIGHLIGHT" }
}
