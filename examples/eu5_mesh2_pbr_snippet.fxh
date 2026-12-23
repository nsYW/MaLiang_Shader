PixelShader =
{
	TextureSampler MaliangOpticsLUT
	{
		Index = 14
		MagFilter = "Linear"
		MinFilter = "Linear"
		MipFilter = "Point"
		SampleModeU = "Clamp"
		SampleModeV = "Clamp"
		File = "loading_screen/gfx/FX/maliang_optics_lut.dds"
		srgb = no
	}

	Code
	[[
		float3 MaliangEU5Mesh2SampleAiryBronze( float ThickNm, float NdotV )
		{
			float u = saturate( ( ThickNm - 200.0f ) * 0.0025f );
			float v = lerp( 0.251953f, 0.498047f, saturate( NdotV ) );
			return PdxTex2DLod0( MaliangOpticsLUT, float2( u, v ) ).rgb;
		}

		float3 MaliangEU5Mesh2SampleJadeBeer( float OptDepth, float Purity )
		{
			float u = saturate( OptDepth * 0.666667f );
			float v = lerp( 0.751953f, 0.873047f, saturate( Purity ) );
			return PdxTex2DLod0( MaliangOpticsLUT, float2( u, v ) ).rgb;
		}

		void MaliangEU5Mesh2EnhanceMaterial(
			float3 WorldNormal,
			float3 ViewDir,
			float  Roughness,
			float  Metalness,
			inout float3 AlbedoRGB,
			inout float3 SpecularF0 )
		{
			float NdotV = saturate( dot( WorldNormal, ViewDir ) );
			float BronzeMask = smoothstep( 0.35f, 0.75f, Metalness ) * ( 1.0f - smoothstep( 0.20f, 0.65f, Roughness ) );
			if ( BronzeMask > 0.01f )
			{
				float3 AiryF = MaliangEU5Mesh2SampleAiryBronze( 340.0f, NdotV );
				SpecularF0 = lerp( SpecularF0, AiryF, BronzeMask * 0.28f );
			}
			float JadeMask = saturate( 1.0f - Metalness * 3.0f ) * saturate( ( AlbedoRGB.g - AlbedoRGB.r * 0.70f ) * 2.5f );
			if ( JadeMask > 0.02f )
			{
				float3 Trans = MaliangEU5Mesh2SampleJadeBeer( 0.45f + 0.45f * ( 1.0f - NdotV ), 0.72f );
				AlbedoRGB = lerp( AlbedoRGB, AlbedoRGB * Trans, JadeMask * 0.35f );
			}
		}
	]]
}
