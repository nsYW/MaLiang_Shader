PixelShader =
{
	Code
	[[
		void MaliangHexTileWeights( float2 uv, out float2 uv1, out float2 uv2, out float2 uv3, out float3 w )
		{
			float2 p = uv * 3.4641016f;
			float2 s = float2( p.x - 0.57735027f * p.y, 1.15470054f * p.y );
			float2 idx = floor( s );
			float2 f = frac( s );
			float2 i1, i2, i3;
			if ( f.x > f.y )
			{
				i1 = idx;
				i2 = idx + float2( 1.0f, 0.0f );
				i3 = idx + float2( 1.0f, 1.0f );
				w = float3( 1.0f - f.x, f.x - f.y, f.y );
			}
			else
			{
				i1 = idx;
				i2 = idx + float2( 0.0f, 1.0f );
				i3 = idx + float2( 1.0f, 1.0f );
				w = float3( 1.0f - f.y, f.y - f.x, f.x );
			}
			float2 o1 = MaliangHash3( float3( i1, 1.0f ), 0.13f, 0.27f ).xy;
			float2 o2 = MaliangHash3( float3( i2, 1.0f ), 0.13f, 0.27f ).xy;
			float2 o3 = MaliangHash3( float3( i3, 1.0f ), 0.13f, 0.27f ).xy;
			uv1 = uv + o1;
			uv2 = uv + o2;
			uv3 = uv + o3;
			w = max( w, vec3( 1e-4f ) );
			w = w * w * w;
			w = w * w;
			w /= ( w.x + w.y + w.z );
		}

		float MaliangSamplePomHeight( float2 uv )
		{
			float4 pr = PdxTex2DLod0( PropertiesMap, uv );
			float3 nr = UnpackRRxGNormal( PdxTex2DLod0( NormalMap, uv ) );
			return saturate( pr.r * 0.72f + saturate( nr.z ) * 0.28f );
		}

		float2 MaliangEvalPOM( float2 UV0, float3 V_ts, float Depth, out float FinalH )
		{
			float2 uvOut = UV0;
			FinalH = 1.0f;
			if ( Depth <= 0.0005f )
			{
				return uvOut;
			}
			float2 P = V_ts.xy / max( V_ts.z, 0.25f ) * Depth;
			float2 dUV = P * 0.20f;
			float curLayer = 0.0f;
			float2 curUV = UV0;
			float curH = MaliangSamplePomHeight( curUV );
			float prevUVx = curUV.x;
			float prevUVy = curUV.y;
			float prevH = curH;
			float prevLayer = 0.0f;
			for ( int stepIdx = 0; stepIdx < 5; ++stepIdx )
			{
				if ( curLayer < 1.0f - curH )
				{
					prevUVx = curUV.x;
					prevUVy = curUV.y;
					prevH = curH;
					prevLayer = curLayer;
					curUV -= dUV;
					curLayer += 0.20f;
					curH = MaliangSamplePomHeight( curUV );
				}
			}
			float afterD = ( 1.0f - curH ) - curLayer;
			float beforeD = ( 1.0f - prevH ) - prevLayer;
			float w = saturate( afterD / max( abs( afterD - beforeD ), 1e-4f ) );
			uvOut = lerp( curUV, float2( prevUVx, prevUVy ), w );
			FinalH = lerp( curH, prevH, w );
			return uvOut;
		}

		float MaliangEvalPomShadow( float2 UV, float3 L_ts, float BaseH, float Depth )
		{
			float shadow = 1.0f;
			if ( Depth > 0.0005f && L_ts.z > 0.05f )
			{
				float2 lStep = ( L_ts.xy / max( L_ts.z, 0.25f ) ) * ( Depth * 0.45f );
				float h1 = MaliangSamplePomHeight( UV + lStep * 0.50f );
				float h2 = MaliangSamplePomHeight( UV + lStep );
				float occ = max( ( h1 - BaseH - 0.14f ) * 1.4f, ( h2 - BaseH - 0.24f ) * 0.9f );
				shadow = saturate( 1.0f - saturate( occ ) * 0.72f );
			}
			return shadow;
		}

		void MaliangApplySilkBrocade(
			SMaliangSurface S,
			float2 UV0,
			float2 dUVdx,
			float2 dUVdy,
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

			if ( ClothMask > 0.005f )
			{
				float FineSilk = 1.0f - smoothstep( 0.66f, 0.94f, S.Roughness );
				float4 WeaveN = PdxTex2D( MaliangNoiseLUT, UV0 * float2( 42.0f, 28.0f ) );
				float2 WeaveShift = ( WeaveN.ba - 0.5f ) * 0.26f;
				float WeaveThread = 0.86f + 0.28f * ( WeaveN.r * 0.60f + WeaveN.g * 0.40f );

				float SheenRough = lerp( 0.54f, 0.34f, FineSilk );
				float DirAlb;
				float SheenLTC = MaliangAtomSheenLTC( S.N, S.V, KeyDir, SheenRough, DirAlb );
				float SheenWeight = ( 0.28f + 0.22f * FineSilk ) * ClothMask * ML_CFG_SILK_SHEEN;

				Color *= ( 1.0f - saturate( SheenWeight * DirAlb ) );

				float3 T1 = MaliangSafeNormalize( S.T + S.N * ( 0.16f + WeaveShift.x ) + S.B * WeaveShift.y, S.T );
				float3 T2 = MaliangSafeNormalize( S.B - S.N * ( 0.12f - WeaveShift.y ), S.B );
				float WarpLobe = MaliangAtomSGGXMicroflake( T1, S.V, KeyDir, lerp( 0.38f, 0.24f, FineSilk ), 1.0f );
				float WeftLobe = MaliangAtomSGGXMicroflake( T2, S.V, KeyDir, lerp( 0.46f, 0.30f, FineSilk ), 1.0f );

				float3 SilkLUT = MaliangSampleSilkTint( S.NdotV );
				float3 WarpCol = lerp( DiffuseRGB, DiffuseRGB * SilkLUT * 1.14f + vec3( 0.024f ), 0.30f );
				float3 WeftCol = lerp( DiffuseRGB, DiffuseRGB * float3( 1.05f, 0.99f, 0.93f ) + vec3( 0.018f ), 0.26f );
				float3 DirectSheen = WarpCol * KeyCol * ( SheenLTC * ( 0.32f + 0.22f * FineSilk ) * ShadowTerm );
				float3 DirectAniso = ( WarpCol * WarpLobe * 0.66f + WeftCol * WeftLobe * 0.34f ) * WeaveThread * KeyCol * ( NoL * 0.22f * FineSilk * ShadowTerm );
				float3 IblSheen = ( DiffuseIBL + DiffuseLight * 0.24f ) * ( DirAlb * ( 0.26f + 0.18f * FineSilk ) * WeaveThread * S.MicroAO );

				Color += ( DirectSheen + DirectAniso + IblSheen ) * ( ClothMask * ML_CFG_SILK_SHEEN );
			}

			float WarmGold = smoothstep( 0.34f, 0.58f, DiffuseRGB.r ) * smoothstep( 0.22f, 0.44f, DiffuseRGB.g ) * smoothstep( 1.28f, 1.75f, DiffuseRGB.r / max( DiffuseRGB.b, 0.04f ) );
			float GoldMask = saturate( smoothstep( 0.20f, 0.55f, S.Metalness ) + WarmGold * 0.55f );
			if ( GoldMask > 0.02f )
			{
				float Glint = MaliangEvalStochasticGlint( UV0, dUVdx, dUVdy, S.N, S.T, S.B, H, NoL, S.Roughness );
				float3 GoldCol = lerp( float3( 1.00f, 0.84f, 0.42f ), DiffuseRGB * 1.35f, 0.45f );
				Color += GoldCol * KeyCol * ( Glint * GoldMask * 0.58f * ML_CFG_SILK_GLINT * ShadowTerm * S.MicroAO );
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
			float RootAO = lerp( 0.64f, 1.0f, smoothstep( 0.04f, 0.72f, UV0.y ) );
			float3 FiberL = MaliangAtomFiberChiang(
				S.N, StrandDir, S.V, KeyDir, KeyCol, DiffuseIBL, BaseRGB,
				S.Roughness, ShiftNoise, RootAO, ShadowTerm, S.SpecAO, S.MicroAO, S.NdotV
			);
			Color += FiberL * ( StrandMask * ML_CFG_HAIR_SHEEN );
		}

		void MaliangApplyMaterialMorph(
			int    MorphMode,
			float  MorphStrength,
			float2 UV0,
			float  NdotV,
			inout float3 DiffuseRGB,
			inout float  Roughness,
			inout float  Metalness,
			inout float  SpecRaw,
			out float3   MorphEmissive )
		{
			MorphEmissive = vec3( 0.0f );
			float ms = saturate( MorphStrength );
			if ( MorphMode <= 0 || ms <= 0.005f )
			{
				return;
			}
			float4 mNoise = PdxTex2D( MaliangNoiseLUT, UV0 * 4.5f );
			ms = MaliangAtomBoundaryErode( ms, mNoise.r, 0.42f );
			float luma = dot( DiffuseRGB, float3( 0.2126f, 0.7152f, 0.0722f ) );
			float shadeVar = 0.68f + 0.48f * luma + ( mNoise.r - 0.5f ) * 0.14f;
			if ( MorphMode == 1 )
			{
				DiffuseRGB = lerp( DiffuseRGB, float3( 0.96f, 0.76f, 0.30f ) * shadeVar, ms );
				Roughness = lerp( Roughness, clamp( 0.18f + mNoise.g * 0.14f, 0.12f, 0.42f ), ms );
				Metalness = lerp( Metalness, 0.96f, ms );
				SpecRaw = lerp( SpecRaw, 0.85f, ms );
			}
			else if ( MorphMode == 2 )
			{
				float3 jadeCol = lerp( float3( 0.24f, 0.62f, 0.46f ), float3( 0.62f, 0.86f, 0.74f ), smoothstep( 0.20f, 0.82f, mNoise.r * 0.6f + luma * 0.4f ) );
				DiffuseRGB = lerp( DiffuseRGB, jadeCol * ( 0.78f + 0.34f * shadeVar ), ms );
				Roughness = lerp( Roughness, clamp( 0.14f + mNoise.g * 0.12f, 0.10f, 0.36f ), ms );
				Metalness = lerp( Metalness, 0.02f, ms );
				SpecRaw = lerp( SpecRaw, 0.42f, ms );
				MorphEmissive = float3( 0.16f, 0.48f, 0.36f ) * ( pow( saturate( 1.0f - NdotV ), 2.4f ) * 0.32f * ms );
			}
			else if ( MorphMode == 3 )
			{
				float3 terra = lerp( float3( 0.38f, 0.30f, 0.24f ), float3( 0.52f, 0.44f, 0.36f ), mNoise.r );
				DiffuseRGB = lerp( DiffuseRGB, terra * shadeVar, ms );
				Roughness = lerp( Roughness, clamp( 0.74f + mNoise.g * 0.16f, 0.55f, 0.94f ), ms );
				Metalness = lerp( Metalness, 0.04f, ms );
				SpecRaw = lerp( SpecRaw, 0.08f, ms );
			}
			else if ( MorphMode == 4 )
			{
				float3 iceCol = lerp( float3( 0.44f, 0.74f, 0.94f ), float3( 0.86f, 0.96f, 1.00f ), smoothstep( 0.25f, 0.85f, mNoise.g ) );
				DiffuseRGB = lerp( DiffuseRGB, iceCol * ( 0.75f + 0.32f * luma ), ms );
				Roughness = lerp( Roughness, clamp( 0.12f + mNoise.r * 0.16f, 0.08f, 0.38f ), ms );
				Metalness = lerp( Metalness, 0.05f, ms );
				SpecRaw = lerp( SpecRaw, 0.55f, ms );
				MorphEmissive = float3( 0.45f, 0.78f, 1.00f ) * ( pow( saturate( 1.0f - NdotV ), 2.0f ) * 0.48f * ms );
			}
			else
			{
				float crack = smoothstep( 0.52f, 0.80f, mNoise.r * 0.65f + mNoise.g * 0.35f );
				float3 charCol = float3( 0.07f, 0.055f, 0.050f ) * shadeVar;
				DiffuseRGB = lerp( DiffuseRGB, charCol, ms );
				Roughness = lerp( Roughness, clamp( 0.82f - crack * 0.35f, 0.30f, 0.92f ), ms );
				Metalness = lerp( Metalness, 0.06f, ms );
				float3 ember = MaliangSampleBlackbody( lerp( 1400.0f, 3600.0f, crack ) );
				MorphEmissive = ember * ( crack * 1.65f * ms );
			}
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
				float2 dUVdx = ddx( UV0 );
				float2 dUVdy = ddy( UV0 );
				float uvFoot = max( length( dUVdx ), length( dUVdy ) );
				float3 MaliangT = MaliangSafeNormalize( Input.Tangent, float3( 1.0f, 0.0f, 0.0f ) );
				float3 MaliangB = MaliangSafeNormalize( Input.Bitangent, float3( 0.0f, 1.0f, 0.0f ) );
				float3 MaliangN0 = MaliangSafeNormalize( Input.Normal, float3( 0.0f, 0.0f, 1.0f ) );

				#ifdef MALIANG_EYE
					float3 EyeV0 = MaliangSafeNormalize( CameraPosition - Input.WorldSpacePos, float3( 0.0f, 0.0f, -1.0f ) );
					float EyeLimbusMask;
					float3 EyeIrisN;
					MaliangAtomEyeCorneaRefract( UV0, MaliangN0, MaliangT, MaliangB, EyeV0, 0.44f, ML_CFG_EYE_REFRACT, 1.376f, UV0, EyeLimbusMask, EyeIrisN );
				#endif

				#ifdef MALIANG_NEAREST_AA
					UV0 = MaliangAtomNearestUVAA( UV0, dUVdx, dUVdy, float2( 256.0f, 256.0f ), 1.0f );
				#endif

				#ifdef MALIANG_HOLO_GLITCH
					float2 HoloUvR, HoloUvG, HoloUvB;
					float HoloScanMask;
					MaliangAtomHoloGlitchPrism( UV0, MaliangTime() * ML_CFG_GLOBAL_SPEED, 0.78f, 0.52f, 48.0f, HoloUvR, HoloUvG, HoloUvB, HoloScanMask );
					UV0 = HoloUvG;
				#endif

				#ifdef MALIANG_RELIEF_POM
					float3 PomCamVec = CameraPosition - Input.WorldSpacePos;
					float PomCamDist = length( PomCamVec );
					float3 PomV = MaliangSafeNormalize( PomCamVec, float3( 0.0f, 0.0f, -1.0f ) );
					float3 PomV_ts = float3( dot( PomV, MaliangT ), dot( PomV, MaliangB ), saturate( dot( PomV, MaliangN0 ) ) + 0.05f );
					float PomEffDepth = max( ML_CFG_POM_DEPTH, 0.0f ) * ( 1.0f - smoothstep( 120.0f, 280.0f, PomCamDist ) );
					float PomBaseH;
					UV0 = MaliangEvalPOM( UV0, PomV_ts, PomEffDepth, PomBaseH );
				#endif

				float4 Diffuse;
				float4 Properties;
				float4 NormalSampleRaw;

				#ifdef MALIANG_HEX_TILE
					float2 hUV1, hUV2, hUV3;
					float3 hW;
					MaliangHexTileWeights( UV0, hUV1, hUV2, hUV3, hW );
					Diffuse = PdxTex2DGrad( DiffuseMap, hUV1, dUVdx, dUVdy ) * hW.x
						+ PdxTex2DGrad( DiffuseMap, hUV2, dUVdx, dUVdy ) * hW.y
						+ PdxTex2DGrad( DiffuseMap, hUV3, dUVdx, dUVdy ) * hW.z;
					Properties = PdxTex2DGrad( PropertiesMap, hUV1, dUVdx, dUVdy ) * hW.x
						+ PdxTex2DGrad( PropertiesMap, hUV2, dUVdx, dUVdy ) * hW.y
						+ PdxTex2DGrad( PropertiesMap, hUV3, dUVdx, dUVdy ) * hW.z;
					NormalSampleRaw = PdxTex2DGrad( NormalMap, hUV1, dUVdx, dUVdy ) * hW.x
						+ PdxTex2DGrad( NormalMap, hUV2, dUVdx, dUVdy ) * hW.y
						+ PdxTex2DGrad( NormalMap, hUV3, dUVdx, dUVdy ) * hW.z;
				#elif defined( MALIANG_FLOW_UV )
					float4 flN = PdxTex2D( MaliangNoiseLUT, UV0 * 1.5f );
					float2 flUV0, flUV1;
					float flW;
					MaliangAtomFlowMapDualPhase( UV0, flN.ba, flN.r, MaliangTime() * ML_CFG_GLOBAL_SPEED, 0.14f, 0.28f, float2( 0.24f, 0.20f ), flUV0, flUV1, flW );
					Diffuse = lerp( PdxTex2DGrad( DiffuseMap, flUV0, dUVdx, dUVdy ), PdxTex2DGrad( DiffuseMap, flUV1, dUVdx, dUVdy ), flW );
					Properties = lerp( PdxTex2DGrad( PropertiesMap, flUV0, dUVdx, dUVdy ), PdxTex2DGrad( PropertiesMap, flUV1, dUVdx, dUVdy ), flW );
					NormalSampleRaw = lerp( PdxTex2DGrad( NormalMap, flUV0, dUVdx, dUVdy ), PdxTex2DGrad( NormalMap, flUV1, dUVdx, dUVdy ), flW );
				#elif defined( ENABLE_TEXTURE_OVERRIDE )
					Diffuse = ( HasDiffuseMapOverride > 0.5f ) ? PdxTex2D( DiffuseMapOverride, UV0 ) : PdxTex2D( DiffuseMap, UV0 );
					Properties = ( HasPropertiesMapOverride > 0.5f ) ? PdxTex2D( PropertiesMapOverride, UV0 ) : PdxTex2D( PropertiesMap, UV0 );
					NormalSampleRaw = ( HasNormalMapOverride > 0.5f ) ? PdxTex2D( NormalMapOverride, UV0 ) : PdxTex2D( NormalMap, UV0 );
				#else
					Diffuse = PdxTex2D( DiffuseMap, UV0 );
					Properties = PdxTex2D( PropertiesMap, UV0 );
					NormalSampleRaw = PdxTex2D( NormalMap, UV0 );
				#endif

				#ifdef MALIANG_HOLO_GLITCH
					Diffuse.r = PdxTex2DGrad( DiffuseMap, HoloUvR, dUVdx, dUVdy ).r;
					Diffuse.b = PdxTex2DGrad( DiffuseMap, HoloUvB, dUVdx, dUVdy ).b;
				#endif

				#ifdef MALIANG_SHARPEN_CAS
					Diffuse.rgb = MaliangAtomFfxCAS5(
						Diffuse.rgb,
						PdxTex2DGrad( DiffuseMap, UV0 - dUVdy, dUVdx, dUVdy ).rgb,
						PdxTex2DGrad( DiffuseMap, UV0 - dUVdx, dUVdx, dUVdy ).rgb,
						PdxTex2DGrad( DiffuseMap, UV0 + dUVdx, dUVdx, dUVdy ).rgb,
						PdxTex2DGrad( DiffuseMap, UV0 + dUVdy, dUVdx, dUVdy ).rgb,
						ML_CFG_SHARPEN_CAS
					);
				#endif

				#ifdef MALIANG_VAT_PBR
					float2 VatQ = MaliangUnpackQuant8x2( Input.UV1.y );
					Diffuse = float4( lerp( float3( 0.66f, 0.14f, 0.12f ), float3( 0.88f, 0.72f, 0.38f ), VatQ.x ), 1.0f );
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

				#if defined( MALIANG_SILK ) || defined( MALIANG_NEURAL_BROCADE )
					float4 MicroWeaveN = PdxTex2D( MaliangNoiseLUT, UV0 * float2( 48.0f, 36.0f ) );
					float3 WeaveDetailN = MaliangSafeNormalize( float3( ( MicroWeaveN.ba - 0.5f ) * 0.24f, 1.0f ), float3( 0.0f, 0.0f, 1.0f ) );
					NormalTS = MaliangBlendNormalRNM( NormalTS, WeaveDetailN );
				#endif

				#ifdef MALIANG_PORCELAIN_CRACKLE
					float2 CrkN1, CrkN2;
					float4 Crk1 = MaliangAtomVoronoiCrackle( UV0, ML_CFG_CRACKLE_SCALE, 0.88f, 0.028f, uvFoot, CrkN1 );
					float4 Crk2 = MaliangAtomVoronoiCrackle( UV0 + float2( 0.37f, 0.61f ), ML_CFG_CRACKLE_SCALE * 2.15f, 0.85f, 0.018f, uvFoot, CrkN2 );
					float3 CrkDetailN = MaliangSafeNormalize( float3( ( CrkN1 * Crk1.w * 0.42f + CrkN2 * Crk2.w * 0.24f ), 1.0f ), float3( 0.0f, 0.0f, 1.0f ) );
					NormalTS = MaliangBlendNormalRNM( NormalTS, CrkDetailN );
				#endif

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

				#ifdef MALIANG_IGN_GAUZE
					float GauzeMask = saturate( Diffuse.a * ML_CFG_GLOBAL_OPACITY );
					clip( GauzeMask - MaliangIGN( Input.Position.xy ) );
					OpacAlpha = 1.0f;
				#endif

				float3 DissolveEmissive = vec3( 0.0f );
				#ifdef MALIANG_BURN_DISSOLVE
					float DissAmt = saturate( ML_CFG_DISSOLVE_AMOUNT );
					#ifdef MALIANG_DISSOLVE_ANIM
						float DissCycle = 0.5f - 0.5f * cos( MaliangTime() * 0.85f * ML_CFG_GLOBAL_SPEED );
						DissAmt = saturate( max( DissAmt, DissCycle * 0.82f ) );
					#endif
					if ( DissAmt > 0.005f )
					{
						float4 dNoise = PdxTex2D( MaliangNoiseLUT, UV0 * 3.2f );
						float dField = dNoise.r * 0.62f + dNoise.g * 0.38f;
						float dDelta = dField - DissAmt;
						clip( dDelta );
						float edgeW = max( ML_CFG_DISSOLVE_EDGE, 0.02f );
						float edgeT = 1.0f - smoothstep( 0.0f, edgeW, dDelta );
						#ifdef MALIANG_DISSOLVE_JADE
							float3 dEdgeCol = lerp( float3( 0.20f, 0.92f, 0.74f ), float3( 0.92f, 1.00f, 0.96f ), edgeT );
						#else
							float3 dEdgeCol = MaliangSampleBlackbody( lerp( 1350.0f, 4400.0f, edgeT ) );
						#endif
						DissolveEmissive = dEdgeCol * ( edgeT * edgeT * 2.65f * ML_CFG_GLOBAL_GLOW );
					}
				#endif

				float3x3 TBN = Create3x3( MaliangT, MaliangB, MaliangN0 );
				float3 Normal = normalize( mul( NormalTS, TBN ) );

				#ifdef MALIANG_GYROID_CARVE
					float3 GyrGradN;
					float GyrD = MaliangAtomGyroidCarving( Input.WorldSpacePos, 0.35f * ML_CFG_GLOBAL_SCALE, 0.28f, 0.32f, GyrGradN );
					clip( -GyrD );
					float GyrEdge = 1.0f - smoothstep( 0.0f, 0.14f, -GyrD );
					Normal = MaliangSafeNormalize( lerp( Normal, GyrGradN, GyrEdge * 0.52f ), Normal );
				#endif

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
					SpecRaw = lerp( SpecRaw, max( SpecRaw, 0.06f ), SilkBaseMask );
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
				#ifdef MALIANG_INK_OUTLINE
					float InkNdvGrad = max( length( float2( ddx( NdotV ), ddy( NdotV ) ) ), 0.015f );
				#endif

				float MicroAO, SpecAO, ConvexEdge;
				MaliangComputeMicroGeoAndSpecAA( NormalTS, NormalTSMacro, Normal, Input.WorldSpacePos, NdotV, Roughness, MicroAO, SpecAO, ConvexEdge );

				#ifdef MALIANG_WEINGARTEN_AA
					float WeinH, WeinK;
					float2 WeinAlpha;
					MaliangAtomWeingartenTensor( Input.WorldSpacePos, Normal, MaliangT, MaliangB, vec2( Roughness * Roughness ), 0.18f, WeinH, WeinK, WeinAlpha );
					Roughness = sqrt( saturate( max( WeinAlpha.x, WeinAlpha.y ) ) );
					ConvexEdge = saturate( ConvexEdge + saturate( WeinH * 0.45f + WeinK * 0.20f ) * 0.35f );
				#endif

				float3 AlbedoAdj = Diffuse.rgb;
				float3 MorphEmissive = vec3( 0.0f );
				if ( ML_CFG_MORPH_MODE > 0 )
				{
					MaliangApplyMaterialMorph( ML_CFG_MORPH_MODE, ML_CFG_MORPH_STRENGTH, UV0, NdotV, AlbedoAdj, Roughness, Metalness, SpecRaw, MorphEmissive );
				}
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
				#ifdef MALIANG_SEAM_AA
					float SeamCov = MaliangAtomSeamGridAA( UV0, dUVdx, dUVdy, float2( 4.0f, 4.0f ), 0.025f );
					AlbedoAdj *= ( 1.0f - 0.38f * SeamCov );
					Roughness = saturate( Roughness + 0.22f * SeamCov );
					MicroAO *= ( 1.0f - 0.42f * SeamCov );
				#endif
				#ifdef MALIANG_PORCELAIN_CRACKLE
					float3 IronWire = float3( 0.055f, 0.052f, 0.058f );
					float3 GoldThread = float3( 0.72f, 0.54f, 0.22f );
					AlbedoAdj = lerp( AlbedoAdj, GoldThread, Crk2.w * 0.74f );
					AlbedoAdj = lerp( AlbedoAdj, IronWire, Crk1.w * 0.88f );
					Roughness = lerp( min( Roughness, 0.22f ), 0.62f, saturate( Crk1.w + Crk2.w * 0.55f ) );
					SpecRaw = max( SpecRaw, 0.28f );
				#endif
				#ifdef MALIANG_TOPCOAT_ACCUM
					float TopN = PdxTex2D( MaliangNoiseLUT, UV0 * 3.6f ).r;
					#ifdef MALIANG_TOPCOAT_DUST
						float3 TopCol = float3( 0.56f, 0.48f, 0.38f );
						float TopRough = 0.88f;
						float TopSlope = 0.24f;
						float TopCrev = 0.45f;
					#elif defined( MALIANG_TOPCOAT_MOSS )
						float3 TopCol = float3( 0.16f, 0.34f, 0.14f );
						float TopRough = 0.82f;
						float TopSlope = 0.18f;
						float TopCrev = 0.55f;
					#else
						float3 TopCol = float3( 0.90f, 0.94f, 0.98f );
						float TopRough = 0.34f;
						float TopSlope = 0.32f;
						float TopCrev = 0.28f;
					#endif
					MaliangAtomTopCoatAccum( float3( 0.0f, 1.0f, 0.0f ), TopSlope, ML_CFG_TOPCOAT_COVERAGE, TopCrev, Properties.r, 0.26f, TopN, MicroAO, TopCol, TopRough, 0.55f, AlbedoAdj, Roughness, Metalness, Normal );
				#endif

				float WetEff = saturate( ML_CFG_WETNESS );
				#ifdef MALIANG_WET_SURFACE
					WetEff = max( WetEff, 0.82f );
				#endif
				float WetCoatW = 0.0f;
				float WetCoatR = 0.10f;
				if ( WetEff > 0.01f )
				{
					MaliangAtomWetness( WetEff, Metalness, NdotV, AlbedoAdj, Roughness, SpecRaw, WetCoatW, WetCoatR );
				}

				SMaterialProperties Mat = GetMaterialProperties( AlbedoAdj, Normal, Roughness, SpecRaw, Metalness );

				float3 SurfTFb = ( abs( Normal.y ) < 0.99f ) ? float3( 0.0f, 1.0f, 0.0f ) : float3( 1.0f, 0.0f, 0.0f );
				float3 SurfT = MaliangSafeNormalize( MaliangT - Normal * dot( MaliangT, Normal ), MaliangSafeNormalize( cross( SurfTFb, Normal ), float3( 1.0f, 0.0f, 0.0f ) ) );
				float3 SurfB = cross( Normal, SurfT );
				if ( dot( SurfB, MaliangB ) < 0.0f ) { SurfB = -SurfB; }

				SMaliangSurface S;
				S.WorldPos = Input.WorldSpacePos;
				S.N = Normal;
				S.GeoN = MaliangN0 * FaceSign;
				S.T = SurfT;
				S.B = SurfB;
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

				#ifdef MALIANG_ANALYTIC_THINFILM
					float TfNoise = PdxTex2D( MaliangNoiseLUT, UV0 * 2.4f ).r;
					float3 F_tf = MaliangAtomAiryThinFilmRGB( NdotV, 1.52f, 340.0f + 260.0f * TfNoise, S.F0 );
					S.F0 = saturate( lerp( S.F0, F_tf, 0.72f * ML_CFG_SCALE_IRID ) );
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

				#ifdef MALIANG_RELIEF_POM
					float3 PomL_ts = float3( dot( KeyDir, MaliangT ), dot( KeyDir, MaliangB ), dot( KeyDir, MaliangN0 ) );
					float PomVis = MaliangEvalPomShadow( UV0, PomL_ts, PomBaseH, PomEffDepth );
					DiffuseLight *= PomVis;
					SpecularLight *= PomVis;
				#endif

				#ifdef MALIANG_BODY_AO_SHADOW
					float2 BodyOcc = MaliangAtomBodyAnalyticAOShadow( Input.WorldSpacePos, Normal, KeyDir, 0.0f, 6.0f );
					DiffuseIBL *= BodyOcc.x;
					SpecularIBL *= BodyOcc.x;
					DiffuseLight *= BodyOcc.y;
					SpecularLight *= BodyOcc.y;
				#endif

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
					float3 EyeShadeN = MaliangSafeNormalize( lerp( Normal, EyeIrisN, 0.35f ), Normal );
					MaliangCoreEyeEnhance( EyeShadeN, V, KeyDir, KeyCol, LP._ShadowTerm, Diffuse.rgb, IrisMask, EyeEnvRefl, ML_CFG_EYE_OPTICS, Color );
					Color *= lerp( 1.0f, 0.84f, EyeLimbusMask * saturate( ML_CFG_EYE_OPTICS ) );
					OpacAlpha = 1.0f;
					SsaoTint = PdxTex2D( SSAOColorMap, UV0 ).rgb * MaliangGetEyePalette();
				#endif

				#ifdef MALIANG_SILK
					float ClothMask = SilkBaseMask * smoothstep( 0.16f, 0.46f, Roughness );
					MaliangApplySilkBrocade( S, UV0, dUVdx, dUVdy, Diffuse.rgb, KeyDir, KeyCol, LP._ShadowTerm, DiffuseIBL, DiffuseLight, ClothMask, Color );
					#ifdef MALIANG_A2C_SHARPEN
						OpacAlpha = MaliangSharpenA2C( OpacAlpha, UV0, DiffuseMap, 0.48f );
					#endif
					SsaoTint = Diffuse.rgb * ( 0.14f * ClothMask );
				#endif

				#ifdef MALIANG_JADE
					float3 InteriorFloc = MaliangJadeInteriorParallax( S, UV0, Diffuse.rgb, BeerTint, DiffuseIBL, JadeMask, SmoothMask );
					SMaliangSlab JadeSlab = MaliangSlabLayer(
						MaliangSlabEvalClearcoat( S, Normal, KeyDir, KeyCol, LP, 0.19f, 0.32f * JadeMask * SmoothMask * ML_CFG_CLEARCOAT ),
						MaliangSlabBase( Color + InteriorFloc, Roughness, 0.45f )
					);
					Color = JadeSlab.Radiance;
					SsaoTint = Diffuse.rgb * ( 0.28f * JadeMask );
				#endif

				#ifdef MALIANG_NEURAL_BROCADE
					float3 BrocadeH = MaliangSafeNormalize( V + KeyDir, Normal );
					float BrocadeNoL = saturate( dot( Normal, KeyDir ) );
					float BrocadeNoH = saturate( dot( Normal, BrocadeH ) );
					float3 NeuralBTF = MaliangEvalTinyMLP_Brocade( NdotV, BrocadeNoH, abs( dot( S.T, BrocadeH ) ), abs( dot( S.B, BrocadeH ) ), AlbedoAdj );
					float3 BrocadeIrr = KeyCol * ( BrocadeNoL * LP._ShadowTerm ) + DiffuseIBL * 0.65f;
					SMaliangSlab BrocadeSlab = MaliangSlabLayer(
						MaliangSlabEvalClearcoat( S, S.GeoN, KeyDir, KeyCol, LP, 0.16f, 0.38f * ML_CFG_CLEARCOAT ),
						MaliangSlabBase( Color + NeuralBTF * BrocadeIrr * ( 0.72f * ML_CFG_NEURAL_BROCADE ), Roughness, 0.50f )
					);
					Color = BrocadeSlab.Radiance;
					SsaoTint = AlbedoAdj * 0.16f;
				#endif

				#ifdef MALIANG_BRONZE_LACQUER
					if ( LacquerMask > 0.01f )
					{
						float3 CoatN = MaliangSafeNormalize( lerp( Normal, S.GeoN, 0.42f ), Normal );
						SMaliangSlab LacqSlab = MaliangSlabLayer(
							MaliangSlabEvalClearcoat( S, CoatN, KeyDir, KeyCol, LP, 0.14f, LacquerMask * 0.68f * ML_CFG_CLEARCOAT ),
							MaliangSlabBase( Color, Roughness, 0.55f )
						);
						Color = LacqSlab.Radiance;
					}
					if ( BronzeMask > 0.08f )
					{
						float3 BrH = MaliangSafeNormalize( V + KeyDir, Normal );
						float BrGlint = MaliangEvalStochasticGlint( UV0, dUVdx, dUVdy, Normal, MaliangT, MaliangB, BrH, saturate( dot( Normal, KeyDir ) ), Roughness );
						Color += AlbedoAdj * KeyCol * ( BrGlint * BronzeMask * 0.34f * ML_CFG_SILK_GLINT * LP._ShadowTerm * MicroAO );
					}
					SsaoTint = Diffuse.rgb * ( 0.06f * Metalness );
				#endif

				#ifdef MALIANG_COURT_PBR
					float CourtCoatM = saturate( 1.0f - Metalness * 2.6f ) * ( 1.0f - smoothstep( 0.22f, 0.58f, Roughness ) );
					if ( CourtCoatM > 0.01f )
					{
						SMaliangSlab CourtSlab = MaliangSlabLayer(
							MaliangSlabEvalClearcoat( S, Normal, KeyDir, KeyCol, LP, 0.18f, CourtCoatM * 0.45f * ML_CFG_CLEARCOAT ),
							MaliangSlabBase( Color, Roughness, 0.45f )
						);
						Color = CourtSlab.Radiance;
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
						float3 RimSSS = ( DiffuseIBL + DiffuseLight * 0.30f ) * Diffuse.rgb * ( Grazing * ( 1.0f - NdotV ) * 0.22f * ScaleMask * ( 0.85f + 0.30f * ConvexEdge ) );
						SMaliangSlab ScaleSlab = MaliangSlabLayer(
							MaliangSlabEvalClearcoat( S, Normal, KeyDir, KeyCol, LP, 0.18f, 0.42f * ScaleMask * ML_CFG_CLEARCOAT ),
							MaliangSlabBase( Color + AirySheen * ( Grazing * 0.45f * ScaleMask * ML_CFG_SCALE_IRID ) + RimSSS, Roughness, 0.52f )
						);
						Color = ScaleSlab.Radiance;
						SsaoTint = Diffuse.rgb * ( 0.12f * ScaleMask );
					}
				#endif

				if ( WetCoatW > 0.01f )
				{
					float3 WetN = MaliangSafeNormalize( lerp( Normal, S.GeoN, 0.55f * WetEff ), Normal );
					SMaliangSlab WetSlab = MaliangSlabLayer(
						MaliangSlabEvalClearcoat( S, WetN, KeyDir, KeyCol, LP, WetCoatR, WetCoatW * ML_CFG_CLEARCOAT ),
						MaliangSlabBase( Color, Roughness, saturate( 0.40f + 0.45f * Metalness ) )
					);
					Color = WetSlab.Radiance;
				}

				#ifdef MALIANG_PORCELAIN_CRACKLE
					SMaliangSlab GlazeDual = MaliangSlabDualSpecular( Normal, V, KeyDir, KeyCol, float3( 0.052f, 0.052f, 0.052f ), 0.09f, 0.36f, 0.28f, 0.92f * ML_CFG_CLEARCOAT, LP._ShadowTerm );
					SMaliangSlab GlazeCoat = MaliangSlabEvalClearcoat( S, S.GeoN, KeyDir, KeyCol, LP, 0.08f, 0.58f * ML_CFG_CLEARCOAT );
					SMaliangSlab GeSlab = MaliangSlabLayer( MaliangSlabMix( GlazeCoat, GlazeDual, 0.45f ), MaliangSlabBase( Color, Roughness, 0.42f ) );
					Color = GeSlab.Radiance;
				#endif

				#ifdef MALIANG_DIFFRACTION
					float3 DiffIrr = MaliangAtomDiffractionGrating( Normal, MaliangT, MaliangB, KeyDir, V, ML_CFG_DIFFRACTION_PITCH, 0.65f, Roughness );
					Color += DiffIrr * ( KeyCol * LP._ShadowTerm + DiffuseIBL * 0.55f ) * ( 0.85f * ML_CFG_SCALE_IRID );
				#endif

				#ifdef MALIANG_THIN_WALLED
					SMaliangSlab ThinS = MaliangSlabThinWalled( Normal, V, KeyDir, KeyCol, DiffuseIBL, AlbedoAdj, float3( 0.96f, 0.78f, 0.52f ), 0.04f, 0.74f, Roughness, LP._ShadowTerm );
					Color = lerp( Color, ThinS.Radiance, 0.78f );
				#endif

				#ifdef MALIANG_BURLEY_SSS
					float3 BurleyAdd = MaliangAtomBurleySSS( Normal, V, KeyDir, AlbedoAdj, float3( 0.92f, 0.36f, 0.22f ), max( 0.25f + ConvexEdge * 2.2f, 0.20f ), lerp( 0.24f, 0.88f, Properties.r ) );
					Color += BurleyAdd * ( KeyCol * lerp( 0.38f, 1.0f, LP._ShadowTerm ) + DiffuseIBL * 0.28f ) * ( 0.58f * ML_CFG_SKIN_SSS );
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

				#ifdef MALIANG_NORMAL_R_EMISSIVE
					float EmissMaskR = saturate( NormalSampleRaw.r );
					Color += MaliangAtomPeakGlow( Diffuse.rgb, 0.72f ) * ( EmissMaskR * 1.45f * ML_CFG_GLOBAL_GLOW );
				#endif

				Color += MorphEmissive + DissolveEmissive;

				#ifdef MALIANG_GUOFENG_INK
					float4 InkPulp = PdxTex2D( MaliangNoiseLUT, UV0 * 5.2f );
					float4 InkBristle = PdxTex2D( MaliangNoiseLUT, UV0 * float2( 22.0f, 5.5f ) );
					float InkLuma = saturate( dot( Color, float3( 0.2126f, 0.7152f, 0.0722f ) ) );
					SMaliangSlab InkLayer = MaliangAtomGuofengInkSlab( InkLuma, NdotV, InkPulp.r, InkBristle.g, 0.44f, 0.54f, 0.84f );
					SMaliangSlab InkFinal = MaliangSlabLayer( InkLayer, MaliangSlabBase( Color * float3( 0.96f, 0.93f, 0.86f ), Roughness, 0.35f ) );
					Color = InkFinal.Radiance;
				#endif

				#ifdef MALIANG_CEL_TOON
					#ifdef MALIANG_CEL_HAIR
						float CelRingH = 0.52f;
						float CelRingShift = ( PdxTex2D( MaliangNoiseLUT, UV0 * float2( 16.0f, 3.0f ) ).r - 0.5f ) * 0.14f;
					#else
						float CelRingH = 0.85f;
						float CelRingShift = 0.0f;
					#endif
					float3 CelRimSpec;
					float3 CelBand = MaliangAtomCelTerminator( Normal, KeyDir, V, LP._ShadowTerm, ML_CFG_CEL_THRESH, 0.045f, float3( 0.42f, 0.40f, 0.56f ), float3( 0.96f, 0.38f, 0.22f ), CelRingH, CelRingShift, CelRimSpec );
					Color = AlbedoAdj * CelBand * ( KeyCol * 0.65f + DiffuseIBL * 0.75f + vec3( 0.25f ) ) + CelRimSpec * ( KeyCol * 0.45f + vec3( 0.18f ) );
				#endif

				#ifdef MALIANG_HALFTONE
					#ifdef MALIANG_WOODBLOCK
						float HtMix = 0.82f;
					#else
						float HtMix = 0.0f;
					#endif
					Color = MaliangAtomCMYKHalftone( Color, UV0, 88.0f, uvFoot, HtMix );
				#endif

				#ifdef MALIANG_HEX_SHIELD
					float4 HexF = MaliangAtomHexForcefield( UV0, 14.0f * ML_CFG_GLOBAL_SCALE, 0.048f, uvFoot, length( UV0 - float2( 0.5f, 0.5f ) ), frac( MaliangTime() * 0.45f * ML_CFG_GLOBAL_SPEED ), 0.95f, 0.14f );
					float HexRim = ( 1.0f - NdotV ) * ( 1.0f - NdotV );
					float3 HexCol = float3( 0.18f, 0.78f, 1.00f ) * ( HexF.x * ( 0.45f + 1.35f * HexF.y ) + HexF.z * 0.90f + HexRim * 0.75f );
					Color += HexCol * ML_CFG_GLOBAL_GLOW;
				#endif

				#ifdef MALIANG_HOLO_GLITCH
					float HoloRim = ( 1.0f - NdotV ) * ( 1.0f - NdotV );
					Color = Color * HoloScanMask + float3( 0.12f, 0.52f, 0.78f ) * ( HoloRim * 0.75f * HoloScanMask * ML_CFG_GLOBAL_GLOW );
				#endif

				#ifdef MALIANG_INK_OUTLINE
					float4 InkN = PdxTex2D( MaliangNoiseLUT, UV0 * float2( 16.0f, 9.0f ) );
					float InkStr = saturate( ML_CFG_INK_OUTLINE );
					float RimW = clamp( ( 0.24f + InkNdvGrad * 1.45f ) * InkStr, 0.05f, 0.62f );
					float InkLo = clamp( RimW * 0.34f + ( InkN.g - 0.5f ) * 0.06f, 0.01f, 0.52f );
					float InkHi = max( InkLo + 0.06f, RimW + ( InkN.r - 0.5f ) * 0.10f );
					float InkMask = ( 1.0f - smoothstep( InkLo, InkHi, NdotV ) ) * InkStr;
					float3 SumiCol = float3( 0.026f, 0.024f, 0.028f ) * ( 0.65f + 0.35f * InkN.b );
					Color = lerp( Color, SumiCol, saturate( InkMask * ( 0.86f + 0.14f * InkN.r ) ) );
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
