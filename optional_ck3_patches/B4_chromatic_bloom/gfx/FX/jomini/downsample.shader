Includes = {
	"jomini/posteffect_base.fxh"
	"maliang/maliang_user_config.fxh"
}

PixelShader =
{
	TextureSampler MainScene
	{
		Index = 0
		MagFilter = "Linear"
		MinFilter = "Linear"
		MipFilter = "Point"
		SampleModeU = "Clamp"
		SampleModeV = "Clamp"
	}

	ConstantBuffer( 2 )
	{
		float2 UVScale;
	};

	MainCode PixelShaderDownSampleBrightPass
	{
		Input = "VS_OUTPUT_FULLSCREEN"
		Output = "PDX_COLOR"
		Code
		[[
			PDX_MAIN
			{
				float4 vColor = PdxTex2DLod0( MainScene, Input.uv );
				vColor = clamp( vColor, 0.0f, 65504.0f );
				float peak = max( vColor.r, max( vColor.g, vColor.b ) );
				float valley = min( vColor.r, min( vColor.g, vColor.b ) );
				float vMax = max( 0.0f, peak - BrightThreshold );
				vMax /= ( 0.5f + vMax );

				float lum = dot( vColor.rgb, LUMINANCE_VECTOR );
				float3 satCol = max( lerp( vec3( lum ), vColor.rgb, max( ML_CFG_BLOOM_SATURATION, 1.0f ) ), vec3( 0.0f ) );
				float sp = max( max( satCol.r, max( satCol.g, satCol.b ) ), 0.001f );
				float3 vivid = lerp( vColor.rgb, satCol * ( peak / sp ), saturate( ( peak - valley ) * 2.2f + 0.35f ) );
				float bloomMul = clamp( ML_CFG_BLOOM_STRENGTH, 0.0f, 2.0f );
				float logLuminance = log( max( 0.0f, lum ) + 0.0001f );

				return float4( vivid * ( vMax * bloomMul ), logLuminance );
			}
		]]
	}

	MainCode PixelShaderDownsample
	{
		Input = "VS_OUTPUT_FULLSCREEN"
		Output = "PDX_COLOR"
		Code
		[[
			PDX_MAIN
			{
				float4 Color = PdxTex2DLod0( MainScene, Input.uv * UVScale );
				return Color;
			}
		]]
	}
}

BlendState BlendState
{
	BlendEnable = no
}

DepthStencilState DepthStencilState
{
	DepthEnable = no
	DepthWriteEnable = no
}

Effect downsamplebrightpass
{
	VertexShader = "VertexShaderFullscreen"
	PixelShader = "PixelShaderDownSampleBrightPass"
}

Effect downsample
{
	VertexShader = "VertexShaderFullscreen"
	PixelShader = "PixelShaderDownsample"
}
