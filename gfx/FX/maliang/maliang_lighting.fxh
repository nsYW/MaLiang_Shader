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
			float  CoatW;
			float  CoatR;
		};

		float3 MaliangSurfaceB( SMaliangSurface S )
		{
			return cross( S.N, S.T ) * S.BSign;
		}

		float3 MaliangSampleAiryDielectric( float ThickNm, float NdotV )
		{
			float u = saturate( ( ThickNm - 200.0f ) * 0.0025f );
			float v = lerp( 0.001953125f, 0.248046875f, saturate( NdotV ) );
			return PdxTex2DLod0( MaliangOpticsLUT, float2( u, v ) ).rgb;
		}

		float3 MaliangSampleAiryBronze( float ThickNm, float NdotV )
		{
			float u = saturate( ( ThickNm - 200.0f ) * 0.0025f );
			float v = lerp( 0.251953125f, 0.498046875f, saturate( NdotV ) );
			return PdxTex2DLod0( MaliangOpticsLUT, float2( u, v ) ).rgb;
		}

		float MaliangSampleBlueNoise( float2 ScreenPos )
		{
			float2 p = floor( ScreenPos );
			float2 tile = p - 64.0f * floor( p * 0.015625f );
			return PdxTex2DLod0( MaliangOpticsLUT, ( tile + 0.5f ) * 0.00390625f ).a;
		}

		float4 MaliangSampleBrdfLut( float NdotV, float PerceptualRoughness )
		{
			float v = lerp( 0.501953125f, 0.748046875f, saturate( PerceptualRoughness ) );
			return PdxTex2DLod0( MaliangOpticsLUT, float2( saturate( NdotV ), v ) );
		}

		float3 MaliangSampleSkinSSS( float NdotL, float Curvature )
		{
			float u = saturate( NdotL * 0.5f + 0.5f );
			float v = lerp( 0.751953125f, 0.873046875f, saturate( Curvature ) );
			return PdxTex2DLod0( MaliangOpticsLUT, float2( u, v ) ).rgb;
		}

		float MaliangSampleSkinShadowScatter( float ShadowTerm, float Curvature )
		{
			float v = lerp( 0.751953125f, 0.873046875f, saturate( Curvature ) );
			return PdxTex2DLod0( MaliangOpticsLUT, float2( saturate( ShadowTerm ), v ) ).a;
		}

		float4 MaliangSampleHairAzimuth( float CosPhi, float Beta )
		{
			float u = saturate( CosPhi * 0.5f + 0.5f );
			float v = lerp( 0.876953125f, 0.966796875f, saturate( ( Beta - 0.12f ) * 1.388889f ) );
			return PdxTex2DLod0( MaliangOpticsLUT, float2( u, v ) );
		}

		float3 MaliangSampleBlackbody( float TempK )
		{
			float u = saturate( ( TempK - 1000.0f ) * 0.00009091f );
			return PdxTex2DLod0( MaliangOpticsLUT, float2( u, 0.970703125f ) ).rgb;
		}

		float3 MaliangSampleSilkTint( float NdotV )
		{
			return PdxTex2DLod0( MaliangOpticsLUT, float2( saturate( NdotV ), 0.974609375f ) ).rgb;
		}

		float3 MaliangSampleJadeRim( float Grazing )
		{
			return PdxTex2DLod0( MaliangOpticsLUT, float2( saturate( Grazing ), 0.978515625f ) ).rgb;
		}

		float3 MaliangSamplePrism( float Phase )
		{
			return PdxTex2DLod0( MaliangOpticsLUT, float2( frac( Phase ), 0.982421875f ) ).rgb;
		}

		float3 MaliangSampleJadeBeer( float OptDepth, float Purity )
		{
			float u = saturate( OptDepth * 0.666667f );
			float v = lerp( 0.986328125f, 0.998046875f, saturate( Purity ) );
			return PdxTex2DLod0( MaliangOpticsLUT, float2( u, v ) ).rgb;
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

			#if defined( MALIANG_HAIR ) || defined( MALIANG_FEATHER_FUR ) || defined( MALIANG_FEATHER )
				float hairG = 1.0f - S.NdotV;
				float hairF = 0.046f + 0.16f * ( hairG * hairG * hairG * hairG );
				float3 DiffIBL = DiffuseRad * S.BaseColor * ( 0.62f + 0.38f * S.MicroAO ) * ColoredAO;
				float3 SpecIBL = SpecRad * ( float3( 0.96f, 0.95f, 0.93f ) * hairF + S.BaseColor * ( 0.18f * hairG * hairG ) ) * ( Horizon * Horizon ) * S.SpecAO;
			#elif defined( MALIANG_VELVET )
				float sheenE = S.BrdfLut.b * ML_CFG_SILK_SHEEN;
				float3 SheenTint = lerp( S.BaseColor * 1.35f + vec3( 0.04f ), vec3( 1.0f ), 0.18f );
				float3 DiffIBL = DiffuseRad * DiffCol * ( 0.52f * saturate( 1.0f - sheenE * 0.65f ) ) * ColoredAO;
				float3 SpecIBL = DiffuseRad * SheenTint * ( sheenE * 0.78f * S.MicroAO );
			#else
				float3 DiffIBL = DiffuseRad * ( DiffCol * ( Edss * EonIbl ) + FmsEms ) * ColoredAO;
				float3 SpecIBL = SpecRad * FssEss * ( Horizon * Horizon ) * S.SpecAO;
			#endif
			IblTotal = DiffIBL + SpecIBL;

			if ( S.CoatW > 0.01f )
			{
				#if defined( MALIANG_EYE ) || defined( MALIANG_PORCELAIN_CRACKLE ) || defined( MALIANG_NEURAL_BROCADE ) || defined( MALIANG_TEETH )
					float3 CoatN = S.GeoN;
				#else
					float3 CoatN = MaliangSafeNormalize( lerp( S.N, S.GeoN, 0.42f ), S.N );
				#endif
				float cNoV = saturate( dot( CoatN, S.V ) ) + 1e-5f;
				float4 cLut = MaliangSampleBrdfLut( cNoV, S.CoatR );
				float fCoatIbl = saturate( 0.04f * cLut.x + cLut.y );
				float3 cRefl = reflect( -S.V, CoatN );
				float3 cEnv = PdxTexCubeLod( EnvironmentMap, mul( CubeRot, cRefl ), BurleyToMipSimple( S.CoatR ) ).rgb * CubemapIntensity;
				float cHor = min( 1.0f + dot( cRefl, S.GeoN ), 1.0f );
				IblTotal = IblTotal * ( 1.0f - saturate( S.CoatW * fCoatIbl ) ) + cEnv * ( fCoatIbl * cHor * cHor * S.SpecAO * S.CoatW );
			}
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
			float RawNdotL = dot( S.N, LDir );
			float NdotL = saturate( RawNdotL );

			#if defined( MALIANG_HAIR ) || defined( MALIANG_FEATHER_FUR ) || defined( MALIANG_FEATHER )
				float3 StrandDir = MaliangSafeNormalize( MaliangSurfaceB( S ), float3( 0.0f, 1.0f, 0.0f ) );
				float sinThI = clamp( dot( LDir, StrandDir ), -0.995f, 0.995f );
				float sinThO = clamp( dot( S.V, StrandDir ), -0.995f, 0.995f );
				float thH = 0.5f * ( asin( sinThI ) + asin( sinThO ) );
				float thD = 0.5f * ( asin( sinThO ) - asin( sinThI ) );
				float cosThD = max( cos( thD ), 0.08f );
				float betaM = clamp( S.Roughness * S.Roughness, 0.06f, 0.65f );
				float tiltShift = S.ConvexEdge;
				float dR = thH - ( -0.052f + tiltShift );
				float dTT = thH - ( 0.026f + tiltShift * 0.75f );
				float dTRT = thH - ( 0.082f + tiltShift * 0.70f );
				float mR = exp( -( dR * dR ) / max( 2.0f * betaM * betaM, 0.008f ) ) / max( betaM * 2.5066f, 0.16f );
				float mTT = exp( -( dTT * dTT ) / max( 0.5f * betaM * betaM, 0.004f ) ) / max( betaM * 1.2533f, 0.10f );
				float mTRT = exp( -( dTRT * dTRT ) / max( 4.0f * betaM * betaM, 0.016f ) ) / max( betaM * 3.5449f, 0.22f );

				float3 Vp = S.V - StrandDir * sinThO;
				float3 Lp = LDir - StrandDir * sinThI;
				float cosPhi = clamp( dot( MaliangSafeNormalize( Vp, S.N ), MaliangSafeNormalize( Lp, S.N ) ), -1.0f, 1.0f );
				float4 Az = MaliangSampleHairAzimuth( cosPhi, clamp( S.Roughness, 0.14f, 0.82f ) );

				float fh = 1.0f - cosThD;
				float fh2 = fh * fh;
				float fCuticle = 0.046f + 0.954f * ( fh2 * fh2 * fh );
				float3 MelaninTT = float3( MaliangSafePow( S.BaseColor.r, 0.55f ), MaliangSafePow( S.BaseColor.g, 0.55f ), MaliangSafePow( S.BaseColor.b, 0.55f ) );
				float3 MelaninTRT = S.BaseColor * ( 0.52f + 0.88f * S.BaseColor );
				float wrapVis = lerp( 0.28f, 1.0f, ShadowTerm ) * S.MicroAO;
				float hairLit = saturate( RawNdotL * 0.55f + 0.45f );
				float ttW = saturate( ML_CFG_HAIR_TT_SCATTER );
				float3 LobeR = float3( 0.98f, 0.97f, 0.95f ) * ( mR * Az.r * fCuticle * NdotL * ShadowTerm * S.SpecAO * 0.34f );
				float3 LobeTT = MelaninTT * ( mTT * Az.g * ttW * wrapVis * 0.28f );
				float3 LobeTRT = MelaninTRT * ( mTRT * Az.b * hairLit * ShadowTerm * S.MicroAO * 0.32f );
				float3 MultiHair = S.BaseColor * ( Az.a * hairLit * wrapVis * 0.24f );
				DirectOut += LInt * ( ( LobeR + LobeTT + LobeTRT ) * ML_CFG_HAIR_SHEEN + MultiHair );
				return;
			#endif

			#ifdef MALIANG_SKIN
				if ( RawNdotL > -0.35f )
				{
					float skinCurv = S.ConvexEdge;
					float sssMix = saturate( ML_CFG_SKIN_SSS );
					float3 sssDiff = lerp( vec3( NdotL ), MaliangSampleSkinSSS( RawNdotL, skinCurv ), sssMix );
					float penRed = MaliangSampleSkinShadowScatter( ShadowTerm, skinCurv );
					float3 shCol = lerp( vec3( ShadowTerm ), saturate( vec3( ShadowTerm ) + float3( 0.34f, 0.09f, 0.03f ) * penRed ), sssMix );
					float microS = MaliangMicroShadow( max( NdotL, 0.05f ), S.MicroAO );
					DirectOut += ( S.BaseColor * 0.31830989f ) * sssDiff * LInt * ( shCol * microS );

					if ( NdotL > 1e-4f )
					{
						float Alpha = max( S.Alpha, 0.08f );
						float3 H = MaliangSafeNormalize( S.V + LDir, S.N );
						float NoH = saturate( dot( S.N, H ) );
						float LoH = saturate( dot( LDir, H ) );
						float t = 1.0f - LoH;
						float t2 = t * t;
						float F_sk = 0.028f + 0.972f * ( t2 * t2 * t );
						float aOil = max( Alpha * 0.36f, 0.045f );
						float dWide = MaliangDGGX( NoH, Alpha * Alpha ) * MaliangVSmithGGXFast( S.NdotV, NdotL, Alpha );
						float dOil = MaliangDGGX( NoH, aOil * aOil ) * MaliangVSmithGGXFast( S.NdotV, NdotL, aOil );
						float dualSpec = lerp( dWide, dWide * 0.85f + dOil * 0.15f, saturate( ML_CFG_SKIN_PORE_SHEEN ) );
						float VisSk = ShadowTerm * MaliangMicroShadow( NdotL, S.MicroAO );
						DirectOut += LInt * ( F_sk * dualSpec * NdotL * VisSk );
					}
				}
				return;
			#endif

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
				float3 BaseLight = ( F + ( F * S.F0 ) * DirectMsScale ) * ( LVis * ( SpecDV * SpecAtten ) );

				if ( S.Metalness < 0.995f )
				{
					float3 DiffAlbedo = S.BaseColor * ( 1.0f - S.Metalness );
					#ifdef MALIANG_VELVET
						float vDirAlb;
						float vSheen = MaliangAtomSheenLTC( S.N, S.V, LDir, clamp( S.Roughness * 0.65f, 0.22f, 0.58f ), vDirAlb );
						float3 vTint = lerp( DiffAlbedo * 1.45f + vec3( 0.04f ), vec3( 1.0f ), 0.16f );
						BaseLight = BaseLight * 0.18f + ( DiffAlbedo * ( 0.18f * saturate( 1.0f - vDirAlb * ML_CFG_SILK_SHEEN ) ) + vTint * ( vSheen * 0.85f * ML_CFG_SILK_SHEEN ) ) * ( LVis * NdotL );
					#elif defined( MALIANG_TEETH )
						float3 tDiff = lerp( vec3( NdotL ), MaliangSampleSkinSSS( RawNdotL, 0.35f ), 0.45f );
						BaseLight += ( DiffAlbedo * 0.31830989f ) * saturate( vec3( 1.0f ) - F ) * tDiff * LVis;
					#else
						float EonMix = saturate( ML_CFG_DIFFUSE_EON );
						float3 DiffBRDF = ( EonMix > 0.01f )
							? lerp( DiffAlbedo * 0.31830989f, MaliangEvalEONFast( DiffAlbedo, saturate( S.Roughness * S.Roughness ), EonEFo, LDir, S.V, NdotL, S.NdotV ), EonMix )
							: ( DiffAlbedo * 0.31830989f );
						BaseLight += DiffBRDF * saturate( vec3( 1.0f ) - F ) * ( LVis * NdotL );
					#endif
				}

				if ( S.CoatW > 0.01f )
				{
					#if defined( MALIANG_EYE ) || defined( MALIANG_PORCELAIN_CRACKLE ) || defined( MALIANG_NEURAL_BROCADE ) || defined( MALIANG_TEETH )
						float3 CoatN = S.GeoN;
					#else
						float3 CoatN = MaliangSafeNormalize( lerp( S.N, S.GeoN, 0.42f ), S.N );
					#endif
					float cNoV = saturate( dot( CoatN, S.V ) ) + 1e-5f;
					float cNoL = saturate( dot( CoatN, LDirSpec ) );
					float3 cH = MaliangSafeNormalize( S.V + LDirSpec, CoatN );
					float cNoH = saturate( dot( CoatN, cH ) );
					float cLoH = saturate( dot( LDirSpec, cH ) );
					float cA = max( S.CoatR * S.CoatR, 0.0012f );
					float cD = min( MaliangDGGX( cNoH, cA * cA ), 2400.0f );
					float cV = MaliangVSmithGGXFast( cNoV, cNoL, cA );
					float ct = 1.0f - cLoH;
					float ct2 = ct * ct;
					float cF = 0.04f + 0.96f * ( ct2 * ct2 * ct );
					DirectOut += BaseLight * ( 1.0f - saturate( S.CoatW * cF ) ) + LVis * ( cD * cV * cF * cNoL * SpecNorm * S.CoatW );
				}
				else
				{
					DirectOut += BaseLight;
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
