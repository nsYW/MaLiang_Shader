PixelShader =
{
	Code
	[[
		struct SMaliangSurface
		{
			float3 WorldPos;
			float3 N;
			float3 GeoN;
			float3 T;
			float  BSign;
			float3 V;
			float  NdotV;
			float  Roughness;
			float  Alpha;
			float  Metalness;
			float3 BaseColor;
			float3 F0;
			float  MicroAO;
			float  SpecAO;
			float  ConvexEdge;
			float4 BrdfLut;
			float3 ThinFilmF;
			float  ThinFilmW;
		};

		float3 MaliangSurfaceB( SMaliangSurface S )
		{
			return cross( S.N, S.T ) * S.BSign;
		}

		float3 MaliangSampleAiryDielectric( float ThickNm, float NdotV )
		{
			float u = saturate( ( ThickNm - 200.0f ) * 0.0025f );
			float v = lerp( 0.001953f, 0.248047f, saturate( NdotV ) );
			return PdxTex2DLod0( MaliangOpticsLUT, float2( u, v ) ).rgb;
		}

		float3 MaliangSampleAiryBronze( float ThickNm, float NdotV )
		{
			float u = saturate( ( ThickNm - 200.0f ) * 0.0025f );
			float v = lerp( 0.251953f, 0.498047f, saturate( NdotV ) );
			return PdxTex2DLod0( MaliangOpticsLUT, float2( u, v ) ).rgb;
		}

		float4 MaliangSampleBrdfLut( float NdotV, float PerceptualRoughness )
		{
			float v = lerp( 0.501953f, 0.748047f, saturate( PerceptualRoughness ) );
			return PdxTex2DLod0( MaliangOpticsLUT, float2( saturate( NdotV ), v ) );
		}

		float3 MaliangSampleJadeBeer( float OptDepth, float Purity )
		{
			float u = saturate( OptDepth * 0.666667f );
			float v = lerp( 0.751953f, 0.873047f, saturate( Purity ) );
			return PdxTex2DLod0( MaliangOpticsLUT, float2( u, v ) ).rgb;
		}

		float3 MaliangSampleBlackbody( float TempK )
		{
			float u = saturate( ( TempK - 1000.0f ) * 0.00009091f );
			return PdxTex2DLod0( MaliangOpticsLUT, float2( u, 0.890625f ) ).rgb;
		}

		float3 MaliangSampleSilkTint( float NdotV )
		{
			return PdxTex2DLod0( MaliangOpticsLUT, float2( saturate( NdotV ), 0.921875f ) ).rgb;
		}

		float3 MaliangSampleJadeRim( float Grazing )
		{
			return PdxTex2DLod0( MaliangOpticsLUT, float2( saturate( Grazing ), 0.953125f ) ).rgb;
		}

		float3 MaliangSamplePrism( float Phase )
		{
			return PdxTex2DLod0( MaliangOpticsLUT, float2( frac( Phase ), 0.984375f ) ).rgb;
		}

		void MaliangComputeMicroGeoAndSpecAA(
			float3 NormalTS,
			float3 NormalTSMacro,
			float3 NormalWS,
			float3 WorldPos,
			float  NdotV,
			inout float PerceptualRoughness,
			out float MicroAO,
			out float SpecAO,
			out float ConvexEdge )
		{
			float3 dNdx = ddx_fine( NormalWS );
			float3 dNdy = ddy_fine( NormalWS );
			float ScreenVar = dot( dNdx, dNdx ) + dot( dNdy, dNdy );

			float DetailTilt = saturate( 1.0f - dot( NormalTS, NormalTSMacro ) );
			float aBase = PerceptualRoughness * PerceptualRoughness;
			float a2Filtered = saturate( aBase * aBase + min( 2.0f * ScreenVar, 0.18f ) );
			PerceptualRoughness = sqrt( sqrt( a2Filtered ) );

			#ifdef MALIANG_SKIP_CURVATURE
				float SteepSlope = saturate( 1.0f - abs( NormalTS.z ) );
				float Concave = DetailTilt * 0.68f + SteepSlope * 0.22f;
				MicroAO = saturate( 1.0f - Concave * 0.36f );
				ConvexEdge = 0.0f;
			#else
				float3 dPdx = ddx_fine( WorldPos );
				float3 dPdy = ddy_fine( WorldPos );
				float InvLenX = rsqrt( max( dot( dPdx, dPdx ), 1e-4f ) );
				float InvLenY = rsqrt( max( dot( dPdy, dPdy ), 1e-4f ) );
				float CurvRaw = ( dot( dNdx, dPdx * InvLenX ) * min( InvLenX * 0.45f, 1.0f )
					+ dot( dNdy, dPdy * InvLenY ) * min( InvLenY * 0.45f, 1.0f ) ) * 0.5f;
				float Curv = clamp( CurvRaw, -1.0f, 1.0f );

				float SteepSlope = saturate( 1.0f - abs( NormalTS.z ) );
				float Concave = saturate( -Curv ) * 0.62f + DetailTilt * ( 1.0f - saturate( Curv ) ) * 0.70f + SteepSlope * 0.20f;
				MicroAO = saturate( 1.0f - Concave * 0.40f );
				ConvexEdge = saturate( Curv * 1.10f + DetailTilt * saturate( Curv + 0.25f ) * 0.28f );
			#endif

			float LagardeExp = exp2( -16.0f * PerceptualRoughness - 1.0f );
			SpecAO = saturate( MaliangSafePow( NdotV + MicroAO, LagardeExp ) - 1.0f + MicroAO );
		}

		float MaliangMicroShadow( float NdotL, float MicroAO )
		{
			float Aperture = 2.0f * MicroAO * MicroAO;
			float Vis = saturate( NdotL + Aperture - 1.0f );
			return lerp( 1.0f, Vis * Vis, 0.52f );
		}

		float MaliangVSmithGGXFast( float NdotV, float NdotL, float Alpha )
		{
			return 0.5f / max( lerp( 2.0f * NdotL * NdotV, NdotL + NdotV, Alpha ), 1e-4f );
		}

		float3 MaliangMultiBounceAO( float AO, float3 Albedo )
		{
			float3 a =  2.0404f * Albedo - vec3( 0.3324f );
			float3 b = -4.7951f * Albedo + vec3( 0.6417f );
			float3 c =  2.7552f * Albedo + vec3( 0.6903f );
			return max( vec3( AO ), ( ( AO * a + b ) * AO + c ) * AO );
		}

		float3 MaliangAnisoBentNormal( float3 N, float3 T, float3 B, float3 V, float Aniso, float Roughness )
		{
			float3 anisoDir = ( Aniso >= 0.0f ) ? B : T;
			float3 anisoTan = MaliangSafeNormalize( cross( anisoDir, V ), T );
			float3 bentN = MaliangSafeNormalize( cross( anisoTan, anisoDir ), N );
			float bendAmt = saturate( abs( Aniso ) * clamp( 5.0f * Roughness, 0.0f, 1.0f ) * 0.55f );
			return MaliangSafeNormalize( lerp( N, bentN, bendAmt ), N );
		}

		float3 MaliangEvalTinyMLP_Brocade( float NdotV, float NdotH, float AbsTdotH, float AbsBdotH, float3 BaseRGB )
		{
			float4 x = float4( NdotV, NdotH, AbsTdotH, AbsBdotH );
			float4 h0 = max( vec4( 0.0f ), float4(
				dot( x, float4( -1.35f,  1.85f,  1.20f, -0.45f ) ) - 0.18f,
				dot( x, float4(  0.90f,  1.60f, -0.55f,  1.35f ) ) - 0.24f,
				dot( x, float4( -1.75f,  0.65f,  1.40f,  1.10f ) ) + 0.12f,
				dot( x, float4(  1.25f, -0.85f,  0.95f, -1.20f ) ) + 0.05f
			) );
			float4 h1 = max( vec4( 0.0f ), float4(
				dot( x, float4( -1.60f,  1.10f, -1.10f,  1.50f ) ) + 0.10f,
				dot( x, float4(  0.65f,  2.10f,  0.40f,  0.40f ) ) - 0.52f,
				dot( x, float4( -1.90f,  0.30f,  0.85f,  0.85f ) ) + 0.28f,
				dot( x, float4(  0.40f,  1.45f, -1.25f,  0.75f ) ) - 0.20f
			) );
			float3 neuralOut = saturate( float3(
				dot( h0, float4(  0.48f,  0.22f,  0.62f,  0.18f ) ) + dot( h1, float4(  0.16f,  0.74f,  0.42f, -0.12f ) ),
				dot( h0, float4(  0.34f,  0.54f,  0.28f, -0.10f ) ) + dot( h1, float4(  0.44f,  0.66f,  0.30f,  0.38f ) ),
				dot( h0, float4( -0.14f,  0.48f,  0.18f,  0.52f ) ) + dot( h1, float4(  0.68f,  0.56f,  0.58f,  0.24f ) )
			) );
			float3 tint = lerp( BaseRGB * 1.25f + vec3( 0.08f ), float3( 1.00f, 0.88f, 0.62f ), saturate( h1.y * 0.75f ) );
			return neuralOut * tint;
		}

		float MaliangDGGX( float NdotH, float Alpha2 )
		{
			float d = ( NdotH * NdotH ) * ( Alpha2 - 1.0f ) + 1.0f;
			return Alpha2 / ( 3.14159265f * d * d + 1e-5f );
		}

		float MaliangEFonApprox( float Mu, float Rough )
		{
			float mucomp = 1.0f - saturate( Mu );
			float GoverPi = mucomp * ( 0.05710853f + mucomp * ( 0.49188187f + mucomp * ( -0.33218144f + mucomp * 0.07144300f ) ) );
			return ( 1.0f + Rough * GoverPi ) / ( 1.0f + 0.28783156f * Rough );
		}

		float3 MaliangEvalEONFast( float3 Rho, float Rough, float EonEFo, float3 LDir, float3 VDir, float NoL, float NoV )
		{
			float AF = 1.0f / ( 1.0f + 0.28783156f * Rough );
			float AvgEF = AF * ( 1.0f + 0.07073218f * Rough );
			float s = dot( LDir, VDir ) - NoL * NoV;
			float sovertF = ( s > 0.0f ) ? ( s / max( max( NoL, NoV ), 1e-4f ) ) : s;
			float EFi = MaliangEFonApprox( NoL, Rough );
			float ssW = ( 0.31830989f * AF ) * ( 1.0f + Rough * sovertF );
			float msW = ( ( 0.31830989f * AvgEF ) * max( 1e-6f, 1.0f - EonEFo ) / max( 1e-6f, 1.0f - AvgEF ) ) * max( 1e-6f, 1.0f - EFi );
			return Rho * ssW + ( ( Rho * Rho ) / max( vec3( 1e-4f ), vec3( 1.0f ) - Rho * ( 1.0f - AvgEF ) ) ) * msW;
		}

		float MaliangGlintLevel( float2 UV, float Level, float2 SlopeH, float SlopeVar )
		{
			float Dens = exp2( clamp( 7.0f - Level, 1.0f, 7.0f ) );
			float2 p = UV * Dens;
			float2 cell = floor( p );
			float3 h = MaliangHash3( float3( cell, Level ), Level * 0.125f, 0.37f );
			float2 microSlope = ( h.xy - 0.5f ) * 0.90f;
			float2 ds = SlopeH - microSlope;
			float sparkle = exp( -dot( ds, ds ) / max( SlopeVar, 0.0045f ) );
			float binomGate = smoothstep( 0.42f, 0.88f, h.z );
			float densityNorm = 1.0f / ( 1.0f + exp2( Level * 0.65f ) * 0.28f );
			return sparkle * binomGate * densityNorm;
		}

		float MaliangEvalStochasticGlint(
			float2 UV0,
			float  UvFoot,
			float3 N,
			float3 T,
			float3 B,
			float3 H,
			float  NoL,
			float  Roughness )
		{
			float NoH = saturate( dot( N, H ) );
			float lvlCont = clamp( log2( max( UvFoot * 96.0f, 1e-4f ) ), 0.0f, 6.0f );
			float lvl0 = floor( lvlCont );
			float lvlF = lvlCont - lvl0;
			float2 slopeH = float2( dot( H, T ), dot( H, B ) ) / max( NoH, 0.22f );
			float slopeVar = lerp( 0.006f, 0.042f, saturate( Roughness * Roughness ) );
			float g0 = MaliangGlintLevel( UV0, lvl0, slopeH, slopeVar );
			float g1 = MaliangGlintLevel( UV0, lvl0 + 1.0f, slopeH, slopeVar * 1.45f );
			return lerp( g0, g1, lvlF ) * NoL * smoothstep( 0.15f, 0.55f, NoH );
		}

		float3 MaliangEvalClearcoat(
			SMaliangSurface S,
			float3 CoatN,
			float3 KeyDir,
			float3 KeyCol,
			float  ShadowTerm,
			float CoatRough,
			float CoatWeight,
			out float BaseAtten )
		{
			float NoV = saturate( dot( CoatN, S.V ) ) + 1e-5f;
			float4 cLut = MaliangSampleBrdfLut( NoV, CoatRough );
			float fCoatIbl = saturate( 0.04f * cLut.x + cLut.y );
			BaseAtten = 1.0f - saturate( CoatWeight * fCoatIbl );

			float3 Refl = reflect( -S.V, CoatN );
			float3x3 CubeRot = CastTo3x3( CubemapYRotation );
			float3 EnvSpec = PdxTexCubeLod( EnvironmentMap, mul( CubeRot, Refl ), BurleyToMipSimple( CoatRough ) ).rgb * CubemapIntensity;
			float Horizon = min( 1.0f + dot( Refl, S.GeoN ), 1.0f );
			float3 CoatIBL = EnvSpec * ( fCoatIbl * Horizon * Horizon * S.SpecAO );

			float3 H = MaliangSafeNormalize( S.V + KeyDir, CoatN );
			float NoH = saturate( dot( CoatN, H ) );
			float NoL = saturate( dot( CoatN, KeyDir ) );
			float LoH = saturate( dot( KeyDir, H ) );
			float a = max( CoatRough * CoatRough, 0.002f );
			float D = MaliangDGGX( NoH, a * a );
			float V_c = MaliangVSmithGGXFast( NoV, NoL, a );
			float tH = 1.0f - LoH;
			float tH2 = tH * tH;
			float Fdir = 0.04f + 0.96f * ( tH2 * tH2 * tH );
			float MicroVis = MaliangMicroShadow( NoL, S.MicroAO );
			float3 CoatDir = KeyCol * ( D * V_c * Fdir * NoL * ShadowTerm * MicroVis );

			return ( CoatIBL + CoatDir ) * CoatWeight;
		}

		SMaliangSlab MaliangSlabEvalClearcoat(
			SMaliangSurface S,
			float3 CoatN,
			float3 KeyDir,
			float3 KeyCol,
			float  ShadowTerm,
			float CoatRough,
			float CoatWeight )
		{
			float BaseAtten;
			float3 CoatRad = MaliangEvalClearcoat( S, CoatN, KeyDir, KeyCol, ShadowTerm, CoatRough, CoatWeight, BaseAtten );
			SMaliangSlab top;
			top.Radiance = CoatRad;
			top.Transmittance = vec3( BaseAtten );
			top.Roughness = saturate( CoatRough );
			top.Energy = saturate( CoatWeight * ( 1.0f - BaseAtten ) );
			return top;
		}

		void MaliangEvalUnifiedIBL(
			SMaliangSurface S,
			out float3 IblTotal,
			out float3 RawDiffRad )
		{
			float3x3 CubeRot = CastTo3x3( CubemapYRotation );
			float3 DiffuseRad = PdxTexCubeLod( EnvironmentMap, mul( CubeRot, S.N ), ( PDX_NumMips - 1.0f - PDX_MipOffset ) ).rgb * CubemapIntensity;
			RawDiffRad = DiffuseRad;

			float3 ReflN = S.N;
			float iblRough = S.Roughness;
			#if defined( MALIANG_SILK ) || defined( MALIANG_NEURAL_BROCADE )
				float anisoW = 0.65f * ML_CFG_ANISO_IBL * saturate( 1.0f - S.Metalness * 3.0f );
				ReflN = MaliangAnisoBentNormal( S.N, S.T, MaliangSurfaceB( S ), S.V, anisoW, S.Roughness );
				iblRough = lerp( S.Roughness, S.Roughness * ( 1.0f - 0.38f * abs( anisoW ) ), abs( anisoW ) );
			#elif defined( MALIANG_BRONZE_LACQUER )
				float anisoW = -0.50f * ML_CFG_ANISO_IBL * S.Metalness;
				ReflN = MaliangAnisoBentNormal( S.N, S.T, MaliangSurfaceB( S ), S.V, anisoW, S.Roughness );
				iblRough = lerp( S.Roughness, S.Roughness * ( 1.0f - 0.38f * abs( anisoW ) ), abs( anisoW ) );
			#endif
			float3 ReflDir = reflect( -S.V, ReflN );
			float3 DomRefl = GetSpecularDominantDir( ReflN, ReflDir, S.Alpha );
			float3 SpecRad = PdxTexCubeLod( EnvironmentMap, mul( CubeRot, DomRefl ), BurleyToMipSimple( iblRough ) ).rgb * CubemapIntensity;

			float2 fab = S.BrdfLut.rg;
			float F90 = saturate( 50.0f * max( S.F0.r, max( S.F0.g, S.F0.b ) ) );
			float3 FssEss = S.F0 * fab.x + vec3( fab.y * F90 );
			float Ess = saturate( fab.x + fab.y );
			if ( S.ThinFilmW > 0.005f )
			{
				FssEss = lerp( FssEss, S.ThinFilmF * Ess, S.ThinFilmW );
			}
			float Ems = 1.0f - Ess;
			float Eavg = max( S.BrdfLut.a, 0.14f );
			float3 Favg = S.F0 + ( vec3( 1.0f ) - S.F0 ) * 0.047619f;
			float3 Fms = ( Favg * Favg * Eavg ) / max( vec3( 1e-4f ), vec3( 1.0f ) - Favg * ( 1.0f - Eavg ) );
			float3 FmsEms = Fms * Ems;
			float3 Edss = saturate( vec3( 1.0f ) - ( FssEss + FmsEms ) );
			float EonIbl = lerp( 1.0f, MaliangEFonApprox( S.NdotV, S.Roughness * S.Roughness ), saturate( ML_CFG_DIFFUSE_EON ) );

			float Horizon = min( 1.0f + dot( DomRefl, S.GeoN ), 1.0f );
			float3 DiffCol = S.BaseColor * ( 1.0f - S.Metalness );
			float3 AoAlbedo = lerp( DiffCol, S.F0, S.Metalness );
			float3 ColoredAO = MaliangMultiBounceAO( S.MicroAO, AoAlbedo );
			float3 DiffIBL = DiffuseRad * ( DiffCol * ( Edss * EonIbl ) + FmsEms ) * ColoredAO;
			float3 SpecIBL = SpecRad * FssEss * ( Horizon * Horizon ) * S.SpecAO;
			IblTotal = DiffIBL + SpecIBL;
		}

		void MaliangAccumOneLight(
			SMaliangSurface S,
			float3 LDir,
			float3 LDirSpec,
			float  SpecNorm,
			float3 LInt,
			float  ShadowTerm,
			float  DirectMsScale,
			float  EonEFo,
			float  SssThickness,
			float3 SssCol,
			float  SssStrength,
			inout float3 DirectOut )
		{
			float NdotL = saturate( dot( S.N, LDir ) );
			if ( NdotL > 1e-4f )
			{
				float Alpha = max( S.Alpha, 0.045f );
				float Vis = ShadowTerm * MaliangMicroShadow( NdotL, S.MicroAO ) * lerp( 1.0f, MaliangAtomShadowTerminator( S.GeoN, S.N, LDir, 0.25f ), saturate( ML_CFG_SHADOW_TERMINATOR ) );

				#if defined( MALIANG_COURT_PBR ) && !defined( MALIANG_ENGINE_VIC3 ) && !defined( MALIANG_ENGINE_EU5 )
					float NdotLs = saturate( dot( S.N, LDirSpec ) );
					float3 H = MaliangSafeNormalize( S.V + LDirSpec, S.N );
					float LdotH = saturate( dot( LDirSpec, H ) );
					float SpecAtten = NdotLs * SpecNorm;
				#else
					float NdotLs = NdotL;
					float3 H = MaliangSafeNormalize( S.V + LDir, S.N );
					float LdotH = saturate( dot( LDir, H ) );
					float SpecAtten = NdotL;
				#endif
				float NdotH = saturate( dot( S.N, H ) );
				#if defined( MALIANG_SILK ) || defined( MALIANG_NEURAL_BROCADE )
					float SpecDV = MaliangAtomAnisoGGX( S.N, S.T, MaliangSurfaceB( S ), S.V, LDirSpec, H, S.NdotV, NdotLs, Alpha, 0.45f * ML_CFG_ANISO_IBL * saturate( 1.0f - S.Metalness * 3.0f ) );
				#elif defined( MALIANG_BRONZE_LACQUER )
					float SpecDV = MaliangAtomAnisoGGX( S.N, S.T, MaliangSurfaceB( S ), S.V, LDirSpec, H, S.NdotV, NdotLs, Alpha, -0.42f * ML_CFG_ANISO_IBL * S.Metalness );
				#else
					float SpecDV = MaliangDGGX( NdotH, Alpha * Alpha ) * MaliangVSmithGGXFast( S.NdotV, NdotLs, Alpha );
				#endif

				float t = 1.0f - LdotH;
				float t2 = t * t;
				float t5 = t2 * t2 * t;
				float3 F = S.F0 + ( vec3( 1.0f ) - S.F0 ) * t5;
				#if defined( MALIANG_BRONZE_LACQUER ) || defined( MALIANG_COURT_PBR )
					float EdgeW = saturate( ML_CFG_METAL_EDGE_TINT ) * S.Metalness;
					if ( EdgeW > 0.01f )
					{
						float f82Dip = LdotH * ( t2 * t2 * t2 );
						F = saturate( F - ( ( vec3( 0.056f ) - S.F0 * 0.032f ) * ( f82Dip * 14.2f * EdgeW ) ) );
					}
				#endif
				if ( S.ThinFilmW > 0.005f )
				{
					F = lerp( F, S.ThinFilmF, S.ThinFilmW );
				}
				float3 LVis = LInt * Vis;
				DirectOut += ( F + ( F * S.F0 ) * DirectMsScale ) * ( LVis * ( SpecDV * SpecAtten ) );

				if ( S.Metalness < 0.995f )
				{
					float3 DiffAlbedo = S.BaseColor * ( 1.0f - S.Metalness );
					float EonMix = saturate( ML_CFG_DIFFUSE_EON );
					float3 DiffBRDF = ( EonMix > 0.01f )
						? lerp( DiffAlbedo * 0.31830989f, MaliangEvalEONFast( DiffAlbedo, saturate( S.Roughness * S.Roughness ), EonEFo, LDir, S.V, NdotL, S.NdotV ), EonMix )
						: ( DiffAlbedo * 0.31830989f );
					DirectOut += DiffBRDF * saturate( vec3( 1.0f ) - F ) * ( LVis * NdotL );
				}
			}
			if ( SssStrength > 0.01f && SssThickness > 0.01f )
			{
				float3 HalfS = MaliangSafeNormalize( LDir + S.N * 0.38f, S.N );
				float WrapL = saturate( ( dot( S.N, LDir ) + 0.34f ) * 0.746269f );
				float VdH = saturate( dot( S.V, -HalfS ) );
				float Atten = saturate( ShadowTerm + 0.068f * SssThickness );
				DirectOut += ( ( VdH * VdH + WrapL ) * ( SssStrength * SssThickness * Atten ) ) * LInt * SssCol;
			}
		}

		bool MaliangEvalDirectLights(
			SMaliangSurface S,
			float3 SunDir,
			float3 SunInt,
			float  SunShadow,
			float3 RawDiffRad,
			float  DirectMsScale,
			float  SssThickness,
			float3 SssCol,
			float  SssStrength,
			inout float3 ColorAcc,
			out float3 KeyDir,
			out float3 KeyCol,
			out float  KeyShadow )
		{
			KeyDir = normalize( float3( 0.35f, 0.72f, 0.60f ) );
			KeyCol = vec3( 0.0f );
			KeyShadow = SunShadow;

			float Alpha = max( S.Alpha, 0.045f );
			float EonEFo = MaliangEFonApprox( S.NdotV, saturate( S.Roughness * S.Roughness ) );
			bool Valid = false;
			float BestLum = 0.0f;

			#if defined( MALIANG_COURT_PBR ) && !defined( MALIANG_ENGINE_VIC3 ) && !defined( MALIANG_ENGINE_EU5 )
				int MaxCourtL = min( CourtCurrentLightCount, 12 );
				for ( int ci = 0; ci < MaxCourtL; ++ci )
				{
					float clt = CourtLight_Direction_Type[ci].w;
					float3 LDir = vec3( 0.0f );
					float3 LDirSpec = vec3( 0.0f );
					float  SpecNorm = 1.0f;
					float3 LInt = vec3( 0.0f );
					bool Active = false;
					if ( abs( clt - 1.0f ) < 0.5f )
					{
						LDir = MaliangSafeNormalize( -CourtLight_Direction_Type[ci].xyz, float3( 0.0f, 1.0f, 0.0f ) );
						LDirSpec = LDir;
						LInt = CourtLight_Color_Intensity[ci].rgb;
						Active = ( ( LInt.r + LInt.g + LInt.b ) > 0.001f );
					}
					else if ( clt >= 1.5f && clt <= 5.5f )
					{
						float3 PosToL = CourtLight_Position_Radius[ci].xyz - S.WorldPos;
						float DistSq = max( dot( PosToL, PosToL ), 0.001f );
						float InvDist = rsqrt( DistSq );
						float Dist = DistSq * InvDist;
						LDir = PosToL * InvDist;
						LDirSpec = LDir;
						float Rad = max( CourtLight_Position_Radius[ci].w, 1.0f );
						float sF = 1.0f - smoothstep( 0.0f, Rad, Dist );
						float Atten = ( sF * sF ) / DistSq;
						if ( abs( clt - 2.0f ) < 0.5f )
						{
							float3 SpotDir = MaliangSafeNormalize( CourtLight_Direction_Type[ci].xyz, float3( 0.0f, -1.0f, 0.0f ) );
							float InAng = saturate( CourtLight_InnerCone_OuterCone_ShadowToUse[ci].x ) * 1.5707963f;
							float OutAng = saturate( CourtLight_InnerCone_OuterCone_ShadowToUse[ci].y ) * 1.5707963f;
							float CosI = cos( InAng );
							float CosO = cos( OutAng );
							float AngScale = 1.0f / max( 0.001f, CosI - CosO );
							float AngAtt = saturate( dot( LDir, -SpotDir ) * AngScale - CosO * AngScale );
							Atten *= AngAtt * AngAtt;
						}
						if ( clt > 3.5f )
						{
							MaliangAtomAreaLightMRP( S.WorldPos, S.N, S.V, CourtLight_Position_Radius[ci].xyz, float3( 0.0f, 1.0f, 0.0f ), clamp( Rad * 0.08f, 1.2f, 18.0f ), 0.0f, Alpha, LDirSpec, SpecNorm );
						}
						float Scale = ( clt > 3.5f ) ? ( ( abs( clt - 4.0f ) < 0.5f ) ? ( saturate( dot( -LDir, MaliangSafeNormalize( CourtLight_Direction_Type[ci].xyz, float3( 0.0f, -1.0f, 0.0f ) ) ) ) * 220.0f ) : 120.0f ) : 1000.0f;
						LInt = CourtLight_Color_Intensity[ci].xyz * CourtLight_Color_Intensity[ci].w * ( Scale * Atten );
						Active = ( ( LInt.r + LInt.g + LInt.b ) > 0.001f );
					}
					if ( Active )
					{
						Valid = true;
						int shIdx = int( CourtLight_InnerCone_OuterCone_ShadowToUse[ci].z );
						float courtSh = MaliangCalcCourtShadow( S.WorldPos, CourtLight_Position_Radius[ci].xyz, shIdx );
						MaliangAccumOneLight( S, LDir, LDirSpec, SpecNorm, LInt, courtSh, DirectMsScale, EonEFo, SssThickness, SssCol, SssStrength, ColorAcc );
						float LumC = dot( LInt, float3( 0.2126f, 0.7152f, 0.0722f ) );
						if ( LumC > BestLum )
						{
							BestLum = LumC;
							KeyDir = LDir;
							KeyCol = LInt;
							KeyShadow = courtSh;
						}
					}
				}
			#else
				float SunSum = SunInt.r + SunInt.g + SunInt.b;
				for ( int li = 0; li < 5; ++li )
				{
					float3 LDir = vec3( 0.0f );
					float3 LInt = vec3( 0.0f );
					float  LShad = 1.0f;
					bool   Active = false;

					if ( li < 3 )
					{
						float lt = MaliangGetPortraitLightType( li );
						float3 lcol = Light_Color_Falloff[li].rgb;
						float colSum = lcol.r + lcol.g + lcol.b;
						if ( colSum > 0.005f && colSum < 65000.0f )
						{
							LShad = ( Light_InnerCone_OuterCone_AffectedByShadows[li].z > 0.5f ) ? SunShadow : 1.0f;
							if ( abs( lt - 1.0f ) < 0.01f )
							{
								float3 RawDir = MaliangGetPortraitLightDir( li );
								float dlen2 = dot( RawDir, RawDir );
								if ( abs( dlen2 - 1.0f ) < 0.12f )
								{
									Valid = true;
									Active = true;
									LDir = -RawDir * rsqrt( max( dlen2, 1e-6f ) );
									LInt = lcol;
								}
							}
							else if ( ( abs( lt - 2.0f ) < 0.01f || abs( lt - 3.0f ) < 0.01f ) && Light_Position_Radius[li].w > 2.0f )
							{
								Valid = true;
								float3 PosToLight = Light_Position_Radius[li].xyz - S.WorldPos;
								float DistSq = max( dot( PosToLight, PosToLight ), 1e-6f );
								float InvDist = rsqrt( DistSq );
								float Dist = DistSq * InvDist;
								LDir = PosToLight * InvDist;
								float Atten = CalcLightFalloff( Light_Position_Radius[li].w, Dist, Light_Color_Falloff[li].w );
								if ( abs( lt - 2.0f ) < 0.01f )
								{
									float PdotL = dot( -LDir, MaliangGetPortraitLightDir( li ) );
									float OuterC = Light_InnerCone_OuterCone_AffectedByShadows[li].y;
									float InnerC = max( Light_InnerCone_OuterCone_AffectedByShadows[li].x, OuterC + 1e-4f );
									Atten *= smoothstep( OuterC, InnerC, PdotL );
								}
								if ( Atten > 0.0f )
								{
									Active = true;
									LInt = lcol * Atten;
								}
							}
						}
					}
					else if ( !Valid )
					{
						if ( SunSum > 0.05f )
						{
							if ( li == 3 )
							{
								LDir = SunDir;
								LInt = SunInt;
								LShad = SunShadow;
								Active = true;
							}
							else
							{
								break;
							}
						}
						else
						{
							float LiftScale = 0.65f + 0.55f * clamp( ML_CFG_COURT_AMBIENT_LIFT, 0.0f, 2.5f );
							float isKeyV = ( li == 3 ) ? 1.0f : 0.0f;
							LDir = ( li == 3 ) ? normalize( float3( -0.45f, 0.72f, 0.52f ) ) : MaliangSafeNormalize( S.V * 0.72f + float3( 0.22f, 0.65f, 0.0f ), float3( 0.0f, 1.0f, 0.0f ) );
							LInt = ( max( RawDiffRad, vec3( 0.0f ) ) * lerp( 0.92f, 1.45f, isKeyV ) + float3( 0.20f, 0.17f, 0.14f ) * lerp( 1.0f, 1.38f, isKeyV ) ) * LiftScale;
							LShad = 1.0f;
							Active = true;
						}
					}
					else
					{
						break;
					}

					if ( Active )
					{
						MaliangAccumOneLight( S, LDir, LDir, 1.0f, LInt, LShad, DirectMsScale, EonEFo, SssThickness, SssCol, SssStrength, ColorAcc );
						float attenLum = dot( LInt, float3( 0.2126f, 0.7152f, 0.0722f ) );
						if ( attenLum > BestLum )
						{
							BestLum = attenLum;
							KeyDir = LDir;
							KeyCol = LInt;
							KeyShadow = LShad;
						}
					}
				}
				if ( !Valid && SunSum <= 0.05f )
				{
					float3 BaseDiff = S.BaseColor * ( 1.0f - S.Metalness );
					float3 FloorDiff = MaliangCoreCourtAlbedoFloor( BaseDiff, S.Metalness, ML_CFG_COURT_AMBIENT_LIFT );
					ColorAcc += max( FloorDiff - BaseDiff, vec3( 0.0f ) ) * ( max( RawDiffRad, vec3( 0.0f ) ) + float3( 0.22f, 0.19f, 0.16f ) ) * ( 0.48f * ( 0.65f + 0.55f * clamp( ML_CFG_COURT_AMBIENT_LIFT, 0.0f, 2.5f ) ) );
				}
			#endif
			return Valid;
		}
	]]
}
