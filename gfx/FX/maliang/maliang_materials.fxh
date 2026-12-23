PixelShader =
{
	Code
	[[
		float MaliangDCharlie( float Roughness, float NoH )
		{
			float r = max( Roughness, 0.08f );
			float InvR = 1.0f / r;
			float Sin2H = max( 1.0f - NoH * NoH, 0.0078125f );
			return ( 2.0f + InvR ) * pow( Sin2H, InvR * 0.5f ) * 0.15915494f;
		}

		float MaliangVNeubelt( float NoV, float NoL )
		{
			return saturate( 1.0f / ( 4.0f * ( NoL + NoV - NoL * NoV ) + 1e-4f ) );
		}

		float MaliangGoldGlintFast( float2 UV0, float3 N, float3 T, float3 B, float3 H, float NoL )
		{
			float4 gN = PdxTex2D( MaliangNoiseLUT, UV0 * 18.0f );
			float Presence = smoothstep( 0.56f, 0.84f, gN.r );
			float2 Tilt = ( gN.ba - 0.5f ) * 0.68f;
			float3 MicroN = normalize( N + T * Tilt.x + B * Tilt.y );
			float mNoH = saturate( dot( MicroN, H ) );
			float s2 = mNoH * mNoH;
			float s4 = s2 * s2;
			float s8 = s4 * s4;
			float s16 = s8 * s8;
			return ( s16 * s16 ) * Presence * NoL;
		}

		void MaliangApplySilkBrocade(
			SMaliangSurface S,
			float2 UV0,
			float3 DiffuseRGB,
			float3 KeyDir,
			float3 KeyCol,
			float  ShadowTerm,
			float3 DiffuseIBL,
			float3 DiffuseLight,
			float  ClothMask,
			inout float3 Color )
		{
			float3 H = MaliangSafeNormalize( S.V + KeyDir, S.N );
			float NoL = saturate( dot( S.N, KeyDir ) );
			float NoH = saturate( dot( S.N, H ) );

			if ( ClothMask > 0.005f )
			{
				float FineSilk = 1.0f - smoothstep( 0.66f, 0.94f, S.Roughness );
				float4 WeaveN = PdxTex2D( MaliangNoiseLUT, UV0 * float2( 42.0f, 28.0f ) );
				float2 WeaveShift = ( WeaveN.ba - 0.5f ) * 0.26f;
				float WeaveThread = 0.86f + 0.28f * ( WeaveN.r * 0.60f + WeaveN.g * 0.40f );

				float SheenRough = lerp( 0.54f, 0.34f, FineSilk );
				float D_c = MaliangDCharlie( SheenRough, NoH );
				float V_c = MaliangVNeubelt( S.NdotV, NoL );
				float E_v = S.BrdfLut.b;
				float E_l = MaliangSampleBrdfLut( NoL, SheenRough ).b;
				float SheenWeight = ( 0.34f + 0.28f * FineSilk ) * ClothMask * ML_CFG_SILK_SHEEN;

				Color *= ( 1.0f - saturate( SheenWeight * max( E_v, E_l ) ) );

				float3 T1 = normalize( S.T + S.N * ( 0.16f + WeaveShift.x ) + S.B * WeaveShift.y );
				float3 T2 = normalize( S.B - S.N * ( 0.12f - WeaveShift.y ) );
				float TdotH1 = dot( T1, H );
				float TdotH2 = dot( T2, H );
				float Sin2TH1 = saturate( 1.0f - TdotH1 * TdotH1 );
				float s2 = Sin2TH1 * Sin2TH1;
				float s4 = s2 * s2;
				float WarpLobe = ( s4 * s4 ) * s2 * Sin2TH1;
				float Sin2TH2 = saturate( 1.0f - TdotH2 * TdotH2 );
				float w2 = Sin2TH2 * Sin2TH2;
				float WeftLobe = w2 * w2 * w2;

				float3 SilkLUT = MaliangSampleSilkTint( S.NdotV );
				float3 WarpCol = lerp( DiffuseRGB, DiffuseRGB * SilkLUT * 1.18f + vec3( 0.036f ), 0.34f );
				float3 WeftCol = lerp( DiffuseRGB, DiffuseRGB * float3( 1.06f, 0.99f, 0.92f ) + vec3( 0.028f ), 0.30f );
				float3 DirectCharlie = WarpCol * KeyCol * ( D_c * V_c * NoL * ( 0.38f + 0.28f * FineSilk ) * ShadowTerm );
				float3 DirectAniso = ( WarpCol * WarpLobe * 0.66f + WeftCol * WeftLobe * 0.34f ) * WeaveThread * KeyCol * ( NoL * 0.28f * FineSilk * ShadowTerm );
				float3 IblSheen = ( DiffuseIBL + DiffuseLight * 0.28f ) * ( E_v * ( 0.34f + 0.22f * FineSilk ) * WeaveThread * S.MicroAO );

				Color += ( DirectCharlie + DirectAniso + IblSheen ) * ( ClothMask * ML_CFG_SILK_SHEEN );
			}

			float WarmGold = smoothstep( 0.34f, 0.58f, DiffuseRGB.r ) * smoothstep( 0.22f, 0.44f, DiffuseRGB.g ) * smoothstep( 1.28f, 1.75f, DiffuseRGB.r / max( DiffuseRGB.b, 0.04f ) );
			float GoldMask = saturate( smoothstep( 0.20f, 0.55f, S.Metalness ) + WarmGold * 0.55f );
			if ( GoldMask > 0.02f )
			{
				float Glint = MaliangGoldGlintFast( UV0, S.N, S.T, S.B, H, NoL );
				float3 GoldCol = lerp( float3( 1.00f, 0.84f, 0.42f ), DiffuseRGB * 1.35f, 0.45f );
				Color += GoldCol * KeyCol * ( Glint * GoldMask * 0.40f * ML_CFG_SILK_GLINT * ShadowTerm * S.MicroAO );
			}
		}

		void MaliangApplyHairFeather(
			SMaliangSurface S,
			float2 UV0,
			float3 BaseRGB,
			float3 KeyDir,
			float3 KeyCol,
			float  ShadowTerm,
			float3 DiffuseIBL,
			float  StrandMask,
			inout float3 Color )
		{
			if ( StrandMask <= 0.01f )
			{
				return;
			}
			float4 StrandN = PdxTex2D( MaliangNoiseLUT, UV0 * float2( 14.0f, 3.5f ) );
			float ShiftNoise = ( StrandN.r - 0.5f ) * 0.18f;
			float3 StrandDir = MaliangSafeNormalize( S.B, float3( 0.0f, 1.0f, 0.0f ) );
			float3 T_R   = MaliangSafeNormalize( StrandDir + S.N * ( -0.10f + ShiftNoise ), StrandDir );
			float3 T_TRT = MaliangSafeNormalize( StrandDir + S.N * ( 0.14f + ShiftNoise * 0.85f ), StrandDir );

			float3 H = MaliangSafeNormalize( S.V + KeyDir, S.N );
			float NoL = saturate( dot( S.N, KeyDir ) );
			float TdHR = dot( T_R, H );
			float TdHT = dot( T_TRT, H );
			float SinR = sqrt( saturate( 1.0f - TdHR * TdHR ) );
			float SinT = sqrt( saturate( 1.0f - TdHT * TdHT ) );

			float Smooth = saturate( 1.0f - S.Roughness );
			float SpecR = pow( SinR, lerp( 56.0f, 160.0f, Smooth ) );
			float SpecTRT = pow( SinT, lerp( 22.0f, 64.0f, Smooth ) );
			float BackScatter = saturate( 1.0f - S.NdotV ) * saturate( dot( -KeyDir, S.V ) * 0.5f + 0.5f );

			float g = 1.0f - S.NdotV;
			float g2 = g * g;
			float F_hair = 0.038f + 0.14f * ( g2 * g2 * g );
			float KeyPeak = max( KeyCol.r, max( KeyCol.g, KeyCol.b ) );
			float3 SafeKey = KeyCol / ( 1.0f + KeyPeak * 0.25f );
			float HairLum = max( dot( BaseRGB, float3( 0.2126f, 0.7152f, 0.0722f ) ), 0.005f );
			float DarkDamp = lerp( 0.35f, 1.0f, smoothstep( 0.01f, 0.22f, HairLum ) );

			float3 ColR = lerp( BaseRGB * 0.65f + vec3( 0.35f ), vec3( 0.92f ), 0.35f ) * DarkDamp;
			float3 ColTRT = BaseRGB * ( 0.85f + BaseRGB * 1.60f );
			float3 DirectStrand = ( ColR * ( SpecR * 0.26f ) + ColTRT * ( SpecTRT * 0.42f + BackScatter * 0.16f ) ) * SafeKey * ( F_hair * NoL * ShadowTerm * S.SpecAO );
			float3 RimSheen = DiffuseIBL * BaseRGB * ( g2 * 0.24f * S.MicroAO );

			Color += ( DirectStrand + RimSheen ) * ( StrandMask * ML_CFG_HAIR_SHEEN );
		}

		float3 MaliangJadeInteriorParallax(
			SMaliangSurface S,
			float2 UV0,
			float3 BaseRGB,
			float3 BeerTrans,
			float3 DiffIBL,
			float  JadeMask,
			float  SmoothMask )
		{
			float Mask = JadeMask * SmoothMask * ML_CFG_JADE_PARALLAX;
			if ( Mask <= 0.01f )
			{
				return vec3( 0.0f );
			}
			float NdotV = max( S.NdotV, 0.16f );
			float3 V_ts = float3( dot( S.V, S.T ), dot( S.V, S.B ), NdotV );
			float Eta = 0.621118f;
			float K = 1.0f - ( Eta * Eta ) * ( 1.0f - V_ts.z * V_ts.z );
			float2 StepUV = ( -V_ts.xy * Eta ) / max( sqrt( max( K, 0.05f ) ), 0.25f );

			float4 Shallow = PdxTex2D( MaliangNoiseLUT, UV0 * 3.8f + StepUV * 0.028f );
			float4 Deep    = PdxTex2D( MaliangNoiseLUT, UV0 * 6.4f + StepUV * 0.068f + ( Shallow.ba - 0.5f ) * 0.08f );

			float Floc = smoothstep( 0.34f, 0.86f, Shallow.r * 0.45f + Deep.g * 0.55f );
			float WaterHead = saturate( 0.38f + 0.62f * Shallow.g ) * ( 0.45f + 0.55f * ( 1.0f - V_ts.z ) + S.ConvexEdge * 0.28f );
			float3 InnerCol = lerp( BaseRGB, BaseRGB * float3( 0.92f, 1.12f, 1.04f ) + vec3( 0.05f ), Floc ) * BeerTrans;
			return InnerCol * DiffIBL * ( ( 0.18f + 0.24f * Floc + 0.14f * WaterHead ) * Mask );
		}
	]]

	MainCode PS_maliang_pbr
	{
		Input = "VS_OUTPUT_MALIANG"
		Output = "PS_MALIANG_OUT"
		Code
		[[
			PDX_MAIN
			{
				float2 UV0 = Input.UV0;
				float4 Diffuse;
				float4 Properties;
				float4 NormalSampleRaw;

				#ifdef ENABLE_TEXTURE_OVERRIDE
					Diffuse = ( HasDiffuseMapOverride > 0.5f ) ? PdxTex2D( DiffuseMapOverride, UV0 ) : PdxTex2D( DiffuseMap, UV0 );
					Properties = ( HasPropertiesMapOverride > 0.5f ) ? PdxTex2D( PropertiesMapOverride, UV0 ) : PdxTex2D( PropertiesMap, UV0 );
					NormalSampleRaw = ( HasNormalMapOverride > 0.5f ) ? PdxTex2D( NormalMapOverride, UV0 ) : PdxTex2D( NormalMap, UV0 );
				#else
					Diffuse = PdxTex2D( DiffuseMap, UV0 );
					Properties = PdxTex2D( PropertiesMap, UV0 );
					NormalSampleRaw = PdxTex2D( NormalMap, UV0 );
				#endif

				#if ( defined( MALIANG_HAIR ) && !defined( MALIANG_HAIR_OPAQUE ) ) || defined( MALIANG_FEATHER_FUR )
					clip( Diffuse.a - 1e-4f );
				#endif

				#ifdef MALIANG_SKIP_CURVATURE
					float4 NormalMacroRaw = NormalSampleRaw;
				#else
					float4 NormalMacroRaw = PdxTex2DBias( NormalMap, UV0, 2.5f );
				#endif

				float FaceSign = PDX_IsFrontFace ? 1.0f : -1.0f;
				float3 NormalTS = UnpackRRxGNormal( NormalSampleRaw ) * FaceSign;
				float3 NormalTSMacro = UnpackRRxGNormal( NormalMacroRaw ) * FaceSign;

				#ifdef MALIANG_SKIN
					AddDecals( Diffuse.rgb, NormalTS, Properties, UV0, Input.InstanceIndex, 0, PreSkinColorDecalCount );
					Diffuse.rgb = MaliangColorMaskBlend( Diffuse.rgb, MaliangGetSkinPalette(), Input.InstanceIndex, Diffuse.a );
					AddDecals( Diffuse.rgb, NormalTS, Properties, UV0, Input.InstanceIndex, PreSkinColorDecalCount, DecalCount );
					NormalTSMacro = NormalTS;
				#endif

				#ifdef MALIANG_EYE
					float IrisMask = Diffuse.a;
					Diffuse.rgb = MaliangColorMaskBlend( Diffuse.rgb, MaliangGetEyePalette(), Input.InstanceIndex, IrisMask );
				#endif

				#if defined( MALIANG_HAIR ) || defined( MALIANG_HAIR_OPAQUE )
					Properties *= MaliangGetHairPropMult();
					float HairTintMask = NormalSampleRaw.b;
					Diffuse.rgb = MaliangColorMaskBlend( Diffuse.rgb, MaliangGetHairPalette(), Input.InstanceIndex, HairTintMask );
				#endif

				#if defined( VARIATIONS_ENABLED ) || defined( COA_ENABLED )
					VS_OUTPUT_PDXMESHPORTRAIT PortraitIn = MaliangToPortraitVS( Input );
				#endif

				#ifdef VARIATIONS_ENABLED
					#if defined( MALIANG_ENGINE_VIC3 ) || defined( MALIANG_ENGINE_EU5 )
						ApplyVariationPatterns( PortraitIn, Diffuse, Properties, NormalTS );
					#else
						float4 SecondColorMask = vec4( 0.0f );
						SecondColorMask.r = Properties.r;
						SecondColorMask.g = NormalSampleRaw.b;
						float3 PatternNormal = NormalTS;
						float NormalUVChannel = 0.0f;
						ApplyVariationPatterns( PortraitIn, Diffuse, Properties, PatternNormal, SecondColorMask, NormalUVChannel );
					#endif
				#endif

				#ifdef COA_ENABLED
					#if defined( MALIANG_ENGINE_EU5 )
						float2 CoaUV = Input.UV1 * vCoaOffsetAndScale.zw + vCoaOffsetAndScale.xy;
						float4 CoaCol = PdxTex2D( CoatOfArms, CoaUV );
						Properties.r = 1.0f;
						Diffuse.rgb = Overlay( Diffuse.rgb, CoaCol.rgb );
					#elif !defined( MALIANG_ENGINE_VIC3 )
						Properties.r = 1.0f;
						ApplyCoa( PortraitIn, Diffuse, CoaColor1, CoaColor2, CoaColor3, CoaOffsetAndScale.xy, CoaOffsetAndScale.zw, CoaTexture, Properties.r );
					#endif
				#endif

				float OpacAlpha = MaliangApplyOpacity( Diffuse.a, Input.Position.xy, Input.InstanceIndex );

				float3 MaliangT = normalize( Input.Tangent );
				float3 MaliangB = normalize( Input.Bitangent );
				float3 MaliangN0 = normalize( Input.Normal );
				float3x3 TBN = Create3x3( MaliangT, MaliangB, MaliangN0 );
				float3 Normal = normalize( mul( NormalTS, TBN ) );

				#if defined( VARIATIONS_ENABLED ) && !defined( MALIANG_ENGINE_VIC3 ) && !defined( MALIANG_ENGINE_EU5 )
					float3x3 TBN2 = BuildTangentFrame( Normal, Input.WorldSpacePos, Input.UV1 );
					float3 LayeredNormal = MaliangSafeNormalize( mul( PatternNormal, TBN2 ), Normal );
					Normal = MaliangSafeNormalize( lerp( Normal, LayeredNormal, NormalUVChannel ), Normal );
				#endif

				float Roughness = saturate( Properties.a );
				float SpecRaw   = Properties.g;
				float Metalness = saturate( Properties.b );

				#ifdef MALIANG_COURT_PBR
					SpecRaw = 0.16f;
				#endif
				#ifdef MALIANG_SILK
					float SilkBaseMask = saturate( 1.0f - Metalness * 3.2f );
					SpecRaw = lerp( SpecRaw, max( SpecRaw, 0.09f ), SilkBaseMask );
				#endif
				#ifdef MALIANG_JADE
					float JadeMask = saturate( 1.0f - Metalness * 3.0f );
					float SmoothMask = 1.0f - smoothstep( 0.22f, 0.72f, Roughness );
					SpecRaw = lerp( SpecRaw, max( SpecRaw, 0.30f ), JadeMask * SmoothMask );
				#endif
				#ifdef MALIANG_BRONZE_LACQUER
					float LacquerMask = saturate( 1.0f - Metalness * 2.5f ) * ( 1.0f - smoothstep( 0.30f, 0.74f, Roughness ) );
					SpecRaw = lerp( SpecRaw, max( SpecRaw, 0.18f ), LacquerMask );
				#endif
				#ifdef MALIANG_MYTHIC_SCALE
					float ScaleMask = saturate( 1.0f - Metalness * 2.5f ) * ( 1.0f - smoothstep( 0.46f, 0.84f, Roughness ) );
					SpecRaw = lerp( SpecRaw, max( SpecRaw, 0.20f ), ScaleMask );
				#endif

				SLightingProperties LP = GetSunLightingProperties( Input.WorldSpacePos, ShadowTexture );
				float3 V = LP._ToCameraDir;
				float NdotV = saturate( dot( Normal, V ) ) + 1e-5f;

				float MicroAO, SpecAO, ConvexEdge;
				MaliangComputeMicroGeoAndSpecAA( NormalTS, NormalTSMacro, Normal, Input.WorldSpacePos, NdotV, Roughness, MicroAO, SpecAO, ConvexEdge );

				float3 AlbedoAdj = Diffuse.rgb;
				#if defined( MALIANG_BRONZE_LACQUER ) || defined( MALIANG_COURT_PBR )
					float BronzeMask = smoothstep( 0.32f, 0.72f, Metalness );
					float GrooveMask = saturate( ( 1.0f - MicroAO ) * 2.4f ) * BronzeMask;
					Roughness = max( 0.18f, Roughness - ConvexEdge * 0.08f * BronzeMask );
					AlbedoAdj = lerp( AlbedoAdj, AlbedoAdj * float3( 0.78f, 0.89f, 0.83f ), GrooveMask * ( 0.34f * ML_CFG_BRONZE_PATINA ) );
					AlbedoAdj = lerp( AlbedoAdj, AlbedoAdj * float3( 1.08f, 1.04f, 0.96f ), ConvexEdge * 0.20f * BronzeMask );
				#endif
				#ifdef MALIANG_COURT_PBR
					AlbedoAdj = MaliangCoreCourtAlbedoFloor( AlbedoAdj, Metalness, ML_CFG_COURT_AMBIENT_LIFT );
				#endif

				SMaterialProperties Mat = GetMaterialProperties( AlbedoAdj, Normal, Roughness, SpecRaw, Metalness );

				SMaliangSurface S;
				S.WorldPos = Input.WorldSpacePos;
				S.N = Normal;
				S.GeoN = MaliangN0 * FaceSign;
				S.T = MaliangT;
				S.B = MaliangB;
				S.V = V;
				S.NdotV = NdotV;
				S.Roughness = Roughness;
				S.Alpha = Mat._Roughness;
				S.Metalness = Metalness;
				S.DiffuseColor = Mat._DiffuseColor;
				S.F0 = Mat._SpecularColor;
				S.MicroAO = MicroAO;
				S.SpecAO = SpecAO;
				S.ConvexEdge = ConvexEdge;
				S.BrdfLut = vec4( 0.0f );

				#ifdef MALIANG_MYTHIC_SCALE
					float FilmNoise = PdxTex2D( MaliangNoiseLUT, UV0 * 2.6f ).r;
					float3 F_airy = MaliangSampleAiryDielectric( 320.0f + 240.0f * FilmNoise, NdotV );
					S.F0 = saturate( lerp( S.F0, max( S.F0, F_airy ), saturate( ScaleMask * 0.68f * ML_CFG_SCALE_IRID ) ) );
				#endif

				#if defined( MALIANG_BRONZE_LACQUER ) || defined( MALIANG_COURT_PBR )
					float BronzePatinaMask = smoothstep( 0.35f, 0.75f, Metalness ) * ( 1.0f - smoothstep( 0.20f, 0.62f, Roughness ) );
					if ( BronzePatinaMask > 0.01f )
					{
						float OxNoise = PdxTex2D( MaliangNoiseLUT, UV0 * 3.4f ).g;
						float3 F_ox = MaliangSampleAiryBronze( 260.0f + 190.0f * OxNoise, NdotV );
						S.F0 = lerp( S.F0, F_ox, saturate( BronzePatinaMask * 0.24f * ML_CFG_BRONZE_PATINA ) );
					}
				#endif

				float3 DiffuseIBL, SpecularIBL, DirectMS;
				MaliangEvalUnifiedIBL( S, LP, DiffuseIBL, SpecularIBL, DirectMS );

				float SssThickness = 0.0f;
				float SssStrength = 0.0f;
				float3 SssCol = Diffuse.rgb;
				#ifdef MALIANG_JADE
					SssThickness = lerp( 0.45f, 0.90f, SmoothMask ) * JadeMask * ( 0.85f + 0.35f * ConvexEdge );
					SssStrength = 0.54f * ML_CFG_JADE_SSS;
					float OptDepth = lerp( 0.26f, 1.32f, saturate( NdotV * 0.84f - ConvexEdge * 0.38f ) );
					float Purity = saturate( ( Diffuse.g - Diffuse.r * 0.65f ) * 2.6f + 0.32f );
					float3 BeerTint = MaliangSampleJadeBeer( OptDepth, Purity );
					float3 JadeLUT = MaliangSampleJadeRim( 1.0f - NdotV );
					SssCol = lerp( Diffuse.rgb, Diffuse.rgb * 0.60f + JadeLUT * 0.48f, 0.34f ) * BeerTint;
				#endif

				float3 DiffuseLight, SpecularLight, TranslLight, KeyDir, KeyCol;
				MaliangEvalDirectLights( S, LP, DiffuseIBL, DirectMS, SssThickness, SssCol, SssStrength, DiffuseLight, SpecularLight, TranslLight, KeyDir, KeyCol );

				float3 Color = DiffuseIBL + SpecularIBL + DiffuseLight + SpecularLight + TranslLight;
				float3 SsaoTint = vec3( 0.0f );

				#if defined( VARIATIONS_ENABLED ) && !defined( MALIANG_ENGINE_VIC3 ) && !defined( MALIANG_ENGINE_EU5 )
					ApplyClothFresnel( PortraitIn, CameraPosition, Normal, Color );
				#endif

				#ifdef MALIANG_SKIN
					MaliangCoreSkinEnhance( Normal, V, KeyDir, KeyCol, LP._ShadowTerm, Diffuse.rgb, Roughness, Properties.r, DiffuseIBL, ML_CFG_SKIN_SSS, ML_CFG_SKIN_PORE_SHEEN, Color );
					OpacAlpha = 1.0f;
					SsaoTint = PdxTex2D( SSAOColorMap, UV0 ).rgb * MaliangGetSkinPalette();
				#endif

				#ifdef MALIANG_EYE
					float3 EyeReflDir = reflect( -V, Normal );
					float3 EyeEnvRefl = PdxTexCubeLod( EnvironmentMap, mul( CastTo3x3( LP._CubemapYRotation ), EyeReflDir ), 0.5f ).rgb * LP._CubemapIntensity;
					MaliangCoreEyeEnhance( Normal, V, KeyDir, KeyCol, LP._ShadowTerm, Diffuse.rgb, IrisMask, EyeEnvRefl, ML_CFG_EYE_OPTICS, Color );
					OpacAlpha = 1.0f;
					SsaoTint = PdxTex2D( SSAOColorMap, UV0 ).rgb * MaliangGetEyePalette();
				#endif

				#ifdef MALIANG_SILK
					float ClothMask = SilkBaseMask * smoothstep( 0.16f, 0.46f, Roughness );
					MaliangApplySilkBrocade( S, UV0, Diffuse.rgb, KeyDir, KeyCol, LP._ShadowTerm, DiffuseIBL, DiffuseLight, ClothMask, Color );
					#ifdef MALIANG_A2C_SHARPEN
						OpacAlpha = MaliangSharpenA2C( OpacAlpha, UV0, DiffuseMap, 0.48f );
					#endif
					SsaoTint = Diffuse.rgb * ( 0.14f * ClothMask );
				#endif

				#ifdef MALIANG_JADE
					float3 InteriorFloc = MaliangJadeInteriorParallax( S, UV0, Diffuse.rgb, BeerTint, DiffuseIBL, JadeMask, SmoothMask );
					float CoatAtten;
					float3 JadePolish = MaliangEvalClearcoat( S, Normal, KeyDir, KeyCol, LP, 0.19f, 0.32f * JadeMask * SmoothMask, CoatAtten );
					Color = Color * CoatAtten + InteriorFloc + JadePolish;
					SsaoTint = Diffuse.rgb * ( 0.28f * JadeMask );
				#endif

				#ifdef MALIANG_BRONZE_LACQUER
					if ( LacquerMask > 0.01f )
					{
						float3 CoatN = MaliangSafeNormalize( lerp( Normal, S.GeoN, 0.42f ), Normal );
						float CoatAtten;
						float3 CoatLobe = MaliangEvalClearcoat( S, CoatN, KeyDir, KeyCol, LP, 0.14f, LacquerMask * 0.68f, CoatAtten );
						Color = Color * CoatAtten + CoatLobe;
					}
					SsaoTint = Diffuse.rgb * ( 0.06f * Metalness );
				#endif

				#ifdef MALIANG_COURT_PBR
					float CourtCoatM = saturate( 1.0f - Metalness * 2.6f ) * ( 1.0f - smoothstep( 0.22f, 0.58f, Roughness ) );
					if ( CourtCoatM > 0.01f )
					{
						float CoatAtten;
						float3 CoatLobe = MaliangEvalClearcoat( S, Normal, KeyDir, KeyCol, LP, 0.18f, CourtCoatM * 0.45f, CoatAtten );
						Color = Color * CoatAtten + CoatLobe;
					}
					MaliangCoreCourtRelight( Normal, V, Mat._DiffuseColor, Roughness, Metalness, DiffuseIBL, ML_CFG_COURT_AMBIENT_LIFT, Color );
					float CourtHover = saturate( MaliangGetUserData( Input.InstanceIndex, 0 ).r );
					Color += Color * ( CourtHover * 0.35f );
					SsaoTint = MaliangCoreCourtSSAOColor( Diffuse.rgb, ML_CFG_COURT_AMBIENT_LIFT );
				#endif

				#ifdef MALIANG_MYTHIC_SCALE
					if ( ScaleMask > 0.01f )
					{
						float Grazing = ( 1.0f - NdotV ) * ( 1.0f - NdotV );
						float3 AirySheen = ( Diffuse.rgb * 0.38f + F_airy * 1.45f ) * ( SpecularIBL + SpecularLight * 0.60f + DiffuseIBL * 0.28f );
						float CoatAtten;
						float3 KeratinCoat = MaliangEvalClearcoat( S, Normal, KeyDir, KeyCol, LP, 0.18f, 0.42f * ScaleMask, CoatAtten );
						float3 RimSSS = ( DiffuseIBL + DiffuseLight * 0.30f ) * Diffuse.rgb * ( Grazing * ( 1.0f - NdotV ) * 0.22f * ScaleMask * ( 0.85f + 0.30f * ConvexEdge ) );
						Color = Color * CoatAtten + AirySheen * ( Grazing * 0.45f * ScaleMask * ML_CFG_SCALE_IRID ) + KeratinCoat + RimSSS;
						SsaoTint = Diffuse.rgb * ( 0.12f * ScaleMask );
					}
				#endif

				#ifdef MALIANG_HAIR
					float HairStrandMask = smoothstep( 0.01f, 0.25f, HairTintMask );
					MaliangApplyHairFeather( S, UV0, Diffuse.rgb, KeyDir, KeyCol, LP._ShadowTerm, DiffuseIBL, HairStrandMask, Color );
					#ifdef MALIANG_HAIR_OPAQUE
						OpacAlpha = 1.0f;
					#else
						OpacAlpha = MaliangSharpenA2C( OpacAlpha, UV0, DiffuseMap, 0.48f );
					#endif
					SsaoTint = PdxTex2D( SSAOColorMap, UV0 ).rgb * MaliangGetHairPalette();
				#endif

				#ifdef MALIANG_FEATHER_FUR
					float FurStrandMask = saturate( 1.0f - Metalness * 3.0f );
					MaliangApplyHairFeather( S, UV0, Diffuse.rgb, KeyDir, KeyCol, LP._ShadowTerm, DiffuseIBL, FurStrandMask * 0.78f, Color );
					OpacAlpha = MaliangSharpenA2C( OpacAlpha, UV0, DiffuseMap, 0.46f );
					SsaoTint = Diffuse.rgb * ( 0.12f * FurStrandMask );
				#endif

				#ifdef MALIANG_COURT_PBR
					Color = MaliangToneGuard( Color, ML_CFG_TONEGUARD_KNEE + 2.80f, ML_CFG_TONEGUARD_CEIL + 7.20f, 0.0f );
				#else
					Color = MaliangToneGuard( Color, ML_CFG_TONEGUARD_KNEE, ML_CFG_TONEGUARD_CEIL, 0.0f );
				#endif
				return MaliangPackOutput( float4( Color, OpacAlpha ), float4( SsaoTint, 1.0f ) );
			}
		]]
	}

	MainCode PS_maliang_court_selection
	{
		Input = "VS_OUTPUT_MALIANG"
		Output = "PS_MALIANG_SELECTION"
		Code
		[[
			PDX_MAIN
			{
				PS_MALIANG_SELECTION Out;
				Out.Identifier = uint( MaliangGetUserData( Input.InstanceIndex, 0 ).x );
				return Out;
			}
		]]
	}
}
