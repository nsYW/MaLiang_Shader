Includes = {
	"cw/camera.fxh"
	"cw/utility.fxh"
	"cw/mesh2/pdx_mesh2.fxh"
	"jomini/jomini_lighting.fxh"
	"maliang/maliang_cfg_pbr.fxh"
	"maliang/maliang_vanilla_core.fxh"
}

VertexStruct VS_OUTPUT_MALIANG_MESH2
{
	float4 Position      : PDX_POSITION;
	float3 WorldSpacePos : TEXCOORD0;
	float3 Normal        : TEXCOORD1;
	float3 Tangent       : TEXCOORD2;
	float3 Bitangent     : TEXCOORD3;
	float2 UV0           : TEXCOORD4;
	float2 UV1           : TEXCOORD5;
};

VertexStruct VS_OUTPUT_MALIANG_MESH2_SHADOW
{
	float4 Position : PDX_POSITION;
};

VertexShader =
{
	MainCode VS_maliang_mesh2
	{
		Input = "VS_INPUT_PDXMESH2"
		Output = "VS_OUTPUT_MALIANG_MESH2"
		Code
		[[
			PDX_MAIN
			{
				PDXMESH2_OUTPUT MeshOut = PdxMesh2VertexShader( Input );
				VS_OUTPUT_MALIANG_MESH2 Out;
				Out.Position = MeshOut._Position;
				Out.WorldSpacePos = MeshOut._WorldSpacePosition;
				Out.Normal = MeshOut._Normal;
				Out.Tangent = MeshOut._Tangent;
				Out.Bitangent = MeshOut._Bitangent;
				Out.UV0 = MeshOut._Uv0;
				Out.UV1 = MeshOut._Uv1;
				return Out;
			}
		]]
	}

	MainCode VS_maliang_mesh2_shadow
	{
		Input = "VS_INPUT_PDXMESH2"
		Output = "VS_OUTPUT_MALIANG_MESH2_SHADOW"
		Code
		[[
			PDX_MAIN
			{
				PDXMESH2_OUTPUT MeshOut = PdxMesh2VertexShader( Input );
				VS_OUTPUT_MALIANG_MESH2_SHADOW Out;
				Out.Position = MeshOut._Position;
				return Out;
			}
		]]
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

	MainCode PS_maliang_mesh2_pbr
	{
		Input = "VS_OUTPUT_MALIANG_MESH2"
		Output = "PDX_COLOR"
		Code
		[[
			PDX_MAIN
			{
				float2 UV0 = Input.UV0;
				float4 Diffuse = PdxTex2D( DiffuseMap, UV0 );
				float4 Properties = PdxTex2D( PropertiesMap, UV0 );
				float4 NormalRaw = PdxTex2D( NormalMap, UV0 );

				float FaceSign = PDX_IsFrontFace ? 1.0f : -1.0f;
				float3 NormalTS = UnpackRRxGNormal( NormalRaw );
				float3x3 TBN = Create3x3( MaliangCoreSafeNorm( Input.Tangent, float3( 1.0f, 0.0f, 0.0f ) ), MaliangCoreSafeNorm( Input.Bitangent, float3( 0.0f, 1.0f, 0.0f ) ), MaliangCoreSafeNorm( Input.Normal, float3( 0.0f, 0.0f, 1.0f ) ) );
				float3 Normal = MaliangCoreSafeNorm( mul( NormalTS, TBN ) * FaceSign, Input.Normal * FaceSign );
				float3 V = MaliangCoreSafeNorm( CameraPosition - Input.WorldSpacePos, float3( 0.0f, 0.0f, -1.0f ) );
				float NdotV = saturate( dot( Normal, V ) ) + 1e-5f;

				float Roughness = saturate( Properties.a );
				float Metalness = saturate( Properties.b );
				float MicroAO;
				MaliangCoreSpecAA( Normal, NormalTS, Roughness, MicroAO );

				#ifdef MALIANG_MESH2_BRONZE
					float BronzeMask = smoothstep( 0.34f, 0.74f, Metalness );
					float PatinaAmt = saturate( ( 1.0f - MicroAO ) * 2.2f ) * BronzeMask * ML_CFG_BRONZE_PATINA;
					Diffuse.rgb = lerp( Diffuse.rgb, Diffuse.rgb * float3( 0.44f, 0.74f, 0.62f ) + float3( 0.03f, 0.08f, 0.06f ), PatinaAmt * 0.55f );
					Roughness = lerp( Roughness, 0.82f, PatinaAmt * 0.55f );
					Metalness = lerp( Metalness, 0.10f, PatinaAmt * 0.55f );
				#endif

				#ifdef MALIANG_MESH2_JADE
					float JadeMask = saturate( 1.0f - Metalness * 3.0f );
					float OptDepth = lerp( 0.28f, 1.28f, NdotV );
					float Purity = saturate( ( Diffuse.g - Diffuse.r * 0.65f ) * 2.5f + 0.30f );
					float3 BeerT = PdxTex2DLod0( MaliangOpticsLUT, float2( saturate( OptDepth * 0.666667f ), lerp( 0.986328125f, 0.998046875f, Purity ) ) ).rgb;
					Diffuse.rgb = lerp( Diffuse.rgb, Diffuse.rgb * BeerT, JadeMask * 0.36f * ML_CFG_JADE_SSS );
				#endif

				SMaterialProperties Mat = GetMaterialProperties( Diffuse.rgb, Normal, Roughness, Properties.g, Metalness );
				#ifdef MALIANG_MESH2_BRONZE
					float OxMask = smoothstep( 0.34f, 0.74f, Metalness ) * ( 1.0f - smoothstep( 0.20f, 0.65f, Roughness ) );
					if ( OxMask > 0.01f )
					{
						float3 AiryF = PdxTex2DLod0( MaliangOpticsLUT, float2( 0.35f, lerp( 0.251953125f, 0.498046875f, NdotV ) ) ).rgb;
						Mat._SpecularColor = lerp( Mat._SpecularColor, AiryF, OxMask * 0.28f * ML_CFG_BRONZE_PATINA );
					}
				#endif

				SLightingProperties LP = GetSunLightingProperties( Input.WorldSpacePos, ShadowTexture );
				float3 Color = CalculateSunLighting( Mat, LP, EnvironmentMap );
				Color *= lerp( 1.0f, MicroAO, 0.42f );
				Color = MaliangCoreToneGuard( Color, ML_CFG_TONEGUARD_KNEE, ML_CFG_TONEGUARD_CEIL, 1.0f );
				return float4( Color, Diffuse.a );
			}
		]]
	}

	MainCode PS_maliang_mesh2_shadow
	{
		Input = "VS_OUTPUT_MALIANG_MESH2_SHADOW"
		Output = "void"
		Code
		[[
			PDX_MAIN
			{
			}
		]]
	}
}

BlendState maliang_mesh2_blend
{
	BlendEnable = no
}

RasterizerState maliang_mesh2_shadow_rs
{
	DepthBias = 500
	SlopeScaleDepthBias = 2
}

Effect maliang_eu5_mesh2_pbr
{
	VertexShader = "VS_maliang_mesh2"
	PixelShader = "PS_maliang_mesh2_pbr"
	BlendState = "maliang_mesh2_blend"
	Defines = { "USE_VB" "PDX_MESH2_NORMAL" "PDX_MESH2_TANGENT" "PDX_MESH2_UV0" }
}

Effect maliang_eu5_mesh2_pbrShadow
{
	VertexShader = "VS_maliang_mesh2_shadow"
	PixelShader = "PS_maliang_mesh2_shadow"
	RasterizerState = "maliang_mesh2_shadow_rs"
	Defines = { "USE_VB" }
}

Effect maliang_eu5_mesh2_bronze
{
	VertexShader = "VS_maliang_mesh2"
	PixelShader = "PS_maliang_mesh2_pbr"
	BlendState = "maliang_mesh2_blend"
	Defines = { "USE_VB" "PDX_MESH2_NORMAL" "PDX_MESH2_TANGENT" "PDX_MESH2_UV0" "MALIANG_MESH2_BRONZE" }
}

Effect maliang_eu5_mesh2_bronzeShadow
{
	VertexShader = "VS_maliang_mesh2_shadow"
	PixelShader = "PS_maliang_mesh2_shadow"
	RasterizerState = "maliang_mesh2_shadow_rs"
	Defines = { "USE_VB" }
}

Effect maliang_eu5_mesh2_jade
{
	VertexShader = "VS_maliang_mesh2"
	PixelShader = "PS_maliang_mesh2_pbr"
	BlendState = "maliang_mesh2_blend"
	Defines = { "USE_VB" "PDX_MESH2_NORMAL" "PDX_MESH2_TANGENT" "PDX_MESH2_UV0" "MALIANG_MESH2_JADE" }
}

Effect maliang_eu5_mesh2_jadeShadow
{
	VertexShader = "VS_maliang_mesh2_shadow"
	PixelShader = "PS_maliang_mesh2_shadow"
	RasterizerState = "maliang_mesh2_shadow_rs"
	Defines = { "USE_VB" }
}
