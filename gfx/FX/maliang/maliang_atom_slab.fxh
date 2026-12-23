PixelShader =
{
	Code
	[[
		struct SMaliangSlab
		{
			float3 Radiance;
			float3 Transmittance;
			float  Roughness;
			float  Energy;
		};

		SMaliangSlab MaliangSlabBase( float3 Radiance, float Roughness, float Energy )
		{
			SMaliangSlab s;
			s.Radiance = Radiance;
			s.Transmittance = vec3( 0.0f );
			s.Roughness = saturate( Roughness );
			s.Energy = saturate( Energy );
			return s;
		}

		SMaliangSlab MaliangSlabMix( SMaliangSlab A, SMaliangSlab B, float Weight )
		{
			float w = saturate( Weight );
			SMaliangSlab s;
			s.Radiance = lerp( A.Radiance, B.Radiance, w );
			s.Transmittance = lerp( A.Transmittance, B.Transmittance, w );
			s.Roughness = lerp( A.Roughness, B.Roughness, w );
			s.Energy = lerp( A.Energy, B.Energy, w );
			return s;
		}

		SMaliangSlab MaliangSlabLayer( SMaliangSlab Top, SMaliangSlab Bottom )
		{
			float3 T12 = saturate( Top.Transmittance );
			float3 Rtop = vec3( 1.0f ) - T12;
			float3 InterBounce = vec3( 1.0f ) / max( vec3( 0.15f ), vec3( 1.0f ) - Rtop * ( Bottom.Energy * 0.35f ) );
			SMaliangSlab s;
			s.Radiance = Top.Radiance + Bottom.Radiance * T12 * InterBounce;
			s.Transmittance = T12 * Bottom.Transmittance;
			float rTop2 = Top.Roughness * Top.Roughness;
			float rBot2 = Bottom.Roughness * Bottom.Roughness;
			float avgT = saturate( ( T12.r + T12.g + T12.b ) * 0.333333f );
			s.Roughness = sqrt( saturate( rBot2 + rTop2 * ( 1.0f - avgT ) ) );
			s.Energy = saturate( Top.Energy + Bottom.Energy * ( 1.0f - Top.Energy ) );
			return s;
		}

		float3 MaliangAtomCoatDarkening(
			float3 BaseAlbedo, float BaseRough, float CoatIor, float CoatWeight,
			float3 CoatTint, float NdotV, float DarkenStrength )
		{
			float eta = clamp( CoatIor, 1.001f, 3.0f );
			float invEta = 1.0f / eta;
			float Kr = saturate( -1.4399f * invEta * invEta + 0.7099f * invEta + 0.6681f + 0.0636f * eta );
			float f0 = ( eta - 1.0f ) / ( eta + 1.0f ); f0 *= f0;
			float t = 1.0f - saturate( NdotV );
			float t2 = t * t;
			float Ks = f0 + ( 1.0f - f0 ) * ( t2 * t2 * t );
			float K0 = lerp( Ks, Kr, saturate( BaseRough ) );
			float3 delta = ( 1.0f - K0 ) / max( vec3( 1e-4f ), vec3( 1.0f ) - saturate( BaseAlbedo ) * ( K0 * CoatTint * CoatTint ) );
			return lerp( vec3( 1.0f ), delta, saturate( CoatWeight * DarkenStrength ) );
		}

		void MaliangAtomWetness(
			float WetMask, float Metalness, float NdotV,
			inout float3 Albedo, inout float Roughness, inout float SpecRaw,
			out float CoatWeight, out float CoatRough )
		{
			float w = saturate( WetMask );
			float Porosity = saturate( ( 1.0f - Metalness ) * smoothstep( 0.20f, 0.85f, Roughness ) );
			float3 TirDark = MaliangAtomCoatDarkening( Albedo, Roughness, 1.333f, w * Porosity, vec3( 0.96f ), NdotV, 0.95f );
			Albedo *= TirDark;
			Roughness = lerp( Roughness, min( Roughness, 0.12f ), w * 0.78f );
			SpecRaw = lerp( SpecRaw, max( SpecRaw, 0.24f ), w * ( 1.0f - Metalness ) );
			CoatWeight = w * 0.72f;
			CoatRough = lerp( 0.14f, 0.06f, w );
		}

		float MaliangAtomTopCoatAccum(
			float3 UpDir, float SlopeThresh, float Coverage, float CreviceBias,
			float BaseHeight, float HeightContrast, float Noise, float MicroAO,
			float3 CoatAlbedo, float CoatRough, float FlattenN,
			inout float3 Albedo, inout float Roughness, inout float Metalness, inout float3 N )
		{
			float slope = saturate( ( dot( N, UpDir ) - SlopeThresh ) / max( 1.0f - SlopeThresh, 0.05f ) );
			float phase = saturate( slope * Coverage + ( 1.0f - MicroAO ) * CreviceBias + ( Noise - 0.5f ) * 0.30f );
			float c = max( HeightContrast, 0.02f );
			float cavity = 1.0f - saturate( BaseHeight );
			float mask = saturate( ( cavity + phase * ( 1.0f + c ) - 1.0f ) / c );
			Albedo = lerp( Albedo, CoatAlbedo, mask );
			Roughness = lerp( Roughness, CoatRough, mask );
			Metalness *= ( 1.0f - mask );
			N = MaliangSafeNormalize( lerp( N, UpDir, mask * saturate( FlattenN ) ), N );
			return mask;
		}

		float3 MaliangAtomBurleySSS(
			float3 N, float3 V, float3 L, float3 Albedo,
			float3 MeanFreePath, float Curvature, float Thickness )
		{
			float3 a = clamp( Albedo, vec3( 0.002f ), vec3( 0.998f ) );
			float3 am = abs( a - vec3( 0.8f ) );
			float3 s = vec3( 1.85f ) - a + 7.0f * ( am * am * am );
			float3 invD = s / max( MeanFreePath, vec3( 1e-3f ) );
			float NoL = dot( N, L );
			float rTerm = max( 0.15f - NoL, 0.0f ) / max( Curvature, 0.08f );
			float3 termBleed = ( 0.25f * exp( -rTerm * invD ) + 0.75f * exp( -0.3333333f * rTerm * invD ) ) * smoothstep( -0.45f, 0.18f, NoL );
			float rSlab = max( Thickness, 0.02f ) / max( abs( NoL ), 0.25f );
			float3 slabT = 0.25f * exp( -rSlab * invD ) + 0.75f * exp( -0.3333333f * rSlab * invD );
			float3 hBack = MaliangSafeNormalize( L + N * 0.35f, N );
			float backCone = saturate( dot( V, -hBack ) );
			return a * ( termBleed * 0.31830989f + slabT * ( backCone * backCone * 0.5f ) );
		}

		SMaliangSlab MaliangSlabDualSpecular(
			float3 N, float3 V, float3 L, float3 KeyCol, float3 F0,
			float Rough1, float Rough2, float LobeMix, float SpecWeight, float ShadowVis )
		{
			float NoV = saturate( dot( N, V ) ) + 1e-5f;
			float NoL = saturate( dot( N, L ) );
			float3 H = MaliangSafeNormalize( V + L, N );
			float NoH = saturate( dot( N, H ) );
			float LoH = saturate( dot( L, H ) );
			float a1 = max( Rough1 * Rough1, 0.002f );
			float a2 = clamp( Rough2 * Rough2, 0.015f, 0.999f );
			float a1_2 = a1 * a1;
			float d1Den = NoH * NoH * ( a1_2 - 1.0f ) + 1.0f;
			float D1 = a1_2 / ( 3.14159265f * d1Den * d1Den + 1e-5f );
			float a2_2 = a2 * a2;
			float D2 = ( a2_2 >= 0.998f ) ? 0.31830989f
				: ( ( a2_2 - 1.0f ) / ( 3.14159265f * log( a2_2 ) * ( 1.0f + ( a2_2 - 1.0f ) * NoH * NoH ) ) );
			float V1 = 0.5f / max( lerp( 2.0f * NoL * NoV, NoL + NoV, a1 ), 1e-4f );
			float V2 = 0.5f / max( lerp( 2.0f * NoL * NoV, NoL + NoV, a2 ), 1e-4f );
			float tL = 1.0f - LoH; float tL2 = tL * tL;
			float3 FL = F0 + ( vec3( 1.0f ) - F0 ) * ( tL2 * tL2 * tL );
			float tV = 1.0f - NoV; float tV2 = tV * tV;
			float3 FV = F0 + ( vec3( 1.0f ) - F0 ) * ( tV2 * tV2 * tV );
			float w = saturate( LobeMix );
			float sw = saturate( SpecWeight );
			SMaliangSlab s;
			s.Radiance = FL * KeyCol * ( lerp( D1 * V1, D2 * V2, w ) * NoL * ShadowVis * sw );
			s.Transmittance = saturate( vec3( 1.0f ) - FV * sw );
			s.Roughness = sqrt( lerp( Rough1 * Rough1, Rough2 * Rough2, w ) );
			s.Energy = saturate( max( FV.r, max( FV.g, FV.b ) ) * sw );
			return s;
		}

		SMaliangSlab MaliangSlabThinWalled(
			float3 N, float3 V, float3 L, float3 KeyCol, float3 DiffIBL,
			float3 Albedo, float3 ThinTint, float F0, float TransWeight, float Roughness, float ShadowVis )
		{
			float NoV = saturate( dot( N, V ) ) + 1e-5f;
			float tV = 1.0f - NoV; float tV2 = tV * tV;
			float F = F0 + ( 1.0f - F0 ) * ( tV2 * tV2 * tV );
			float3 tau = pow( clamp( ThinTint, vec3( 0.005f ), vec3( 1.0f ) ), vec3( 1.0f / max( NoV, 0.25f ) ) );
			float3 tau2 = tau * tau;
			float3 denom = max( vec3( 1e-4f ), vec3( 1.0f ) - ( F * F ) * tau2 );
			float oneMinusF2 = ( 1.0f - F ) * ( 1.0f - F );
			float3 Rthin = vec3( F ) + ( oneMinusF2 * F * tau2 ) / denom;
			float3 Tthin = ( oneMinusF2 * tau ) / denom;
			float tw = saturate( TransWeight );
			float NoL_F = saturate( dot( N, L ) );
			float NoL_B = saturate( dot( -N, L ) );
			float fwdPhase = MaliangAtomHGPhase( dot( V, -L ), 0.58f, -0.12f, 0.78f ) * 3.14159265f;
			float3 frontDiff = Albedo * ( ( 1.0f - tw ) * ( NoL_F * ShadowVis * 0.31830989f ) ) * KeyCol;
			float3 backTrans = Tthin * Albedo * ( tw * NoL_B * ( 0.31830989f + fwdPhase * 0.55f ) * lerp( 0.45f, 1.0f, ShadowVis ) ) * KeyCol;
			float3 iblSheet = DiffIBL * Albedo * lerp( vec3( 1.0f ), Tthin, tw );
			SMaliangSlab s;
			s.Radiance = ( frontDiff + backTrans + iblSheet ) * saturate( vec3( 1.0f ) - Rthin );
			s.Transmittance = saturate( Tthin * tw );
			s.Roughness = saturate( Roughness );
			s.Energy = saturate( max( Rthin.r, max( Rthin.g, Rthin.b ) ) );
			return s;
		}

		SMaliangSlab MaliangAtomGuofengInkSlab(
			float ToneVal, float NdotV, float PulpNoise, float BristleNoise,
			float Dryness, float MineralMix, float WashWeight )
		{
			float t = saturate( ToneVal + ( PulpNoise - 0.5f ) * 0.22f );
			float wash = 1.0f - smoothstep( 0.14f, 0.84f, t );
			float edgePool = saturate( 4.0f * wash * ( 1.0f - wash ) );
			float dryCut = saturate( Dryness * ( 0.32f + 0.68f * ( 1.0f - NdotV ) ) );
			float feibai = smoothstep( max( dryCut - 0.14f, 0.0f ), min( dryCut + 0.14f, 1.0f ) + 0.01f, BristleNoise );
			float cunfa = smoothstep( 0.25f, 0.78f, saturate( wash * feibai + edgePool * 0.35f * PulpNoise ) );
			float3 sumiInk = float3( 0.035f, 0.040f, 0.048f );
			float3 shilu   = float3( 0.14f, 0.45f, 0.36f );
			float3 shiqing = float3( 0.11f, 0.29f, 0.56f );
			float3 ochre   = float3( 0.78f, 0.58f, 0.30f );
			float3 mineral = lerp( lerp( shiqing, shilu, smoothstep( 0.18f, 0.62f, t ) ), ochre, smoothstep( 0.62f, 0.92f, t ) );
			float3 pigment = lerp( sumiInk, mineral, saturate( MineralMix ) * ( 1.0f - edgePool * 0.48f ) );
			float cov = saturate( cunfa * saturate( WashWeight ) );
			SMaliangSlab s;
			s.Radiance = pigment * ( 0.85f + 0.30f * PulpNoise ) * cov;
			s.Transmittance = vec3( 1.0f - cov );
			s.Roughness = lerp( 0.88f, 0.54f, edgePool );
			s.Energy = cov;
			return s;
		}

		void MaliangAtomLiquidVessel(
			float3 LocalP, float3 N, float3 V, float3 UpL,
			float FillH, float Radius, float2 TiltXZ, float SloshAmp, float Time, float3 SigmaAbs,
			out float LiqMask, out float FoamMask, out float3 SurfN, out float3 BeerTrans )
		{
			float rSafe = max( Radius, 1e-4f );
			float3 nL = MaliangSafeNormalize( UpL + float3( TiltXZ.x, 0.0f, TiltXZ.y ), UpL );
			float radP = length( LocalP - UpL * dot( LocalP, UpL ) );
			float rip = sin( radP * 18.0f - Time * 4.5f ) * ( 0.012f * rSafe * SloshAmp );
			float s = dot( LocalP, nL ) - FillH - rip;
			float3 dIn = refract( -V, N, 0.666667f );
			if ( dot( dIn, dIn ) < 1e-4f ) { dIn = -V; }
			float dn = dot( dIn, nL );
			float tPlane = ( s > 0.0f && dn < -1e-4f ) ? ( -s / dn ) : -1.0f;
			float3 qTop = LocalP + dIn * max( tPlane, 0.0f );
			float3 radVec = qTop - UpL * dot( qTop, UpL );
			float rhoTop = length( radVec ) / rSafe;
			float hitTop = ( tPlane > 0.0f ) ? ( 1.0f - smoothstep( 0.94f, 1.02f, rhoTop ) ) : 0.0f;
			float hitWall = 1.0f - smoothstep( -0.02f * rSafe, 0.02f * rSafe, s );
			float wallMen = exp( -abs( s ) / max( 0.06f * rSafe, 1e-4f ) );
			LiqMask = saturate( max( hitWall, hitTop ) );
			FoamMask = saturate( smoothstep( 0.78f, 0.98f, rhoTop ) * hitTop + wallMen * 0.35f * SloshAmp );
			float3 radDir = MaliangSafeNormalize( radVec, float3( 1.0f, 0.0f, 0.0f ) );
			float menCurve = smoothstep( 0.68f, 1.00f, rhoTop ) * 0.55f;
			float3 topN = MaliangSafeNormalize( nL - radDir * menCurve + float3( cos( qTop.x * 16.0f + Time * 4.0f ), 0.0f, sin( qTop.z * 16.0f - Time * 3.5f ) ) * ( 0.05f * SloshAmp ), nL );
			SurfN = ( hitTop > hitWall ) ? topN : MaliangSafeNormalize( N + nL * ( wallMen * 0.28f ), N );
			float chord = ( hitWall >= hitTop ) ? ( 2.0f * rSafe * max( abs( dot( N, V ) ), 0.18f ) ) : ( rSafe * max( 1.0f - rhoTop * rhoTop * 0.65f, 0.12f ) );
			BeerTrans = exp( -SigmaAbs * chord );
		}

		bool MaliangAtomGoursatCrystal(
			float3 RayO, float3 RayD, float3 Abc, float BoundR,
			out float3 HitPos, out float3 HitNormal, out float SlabThick )
		{
			HitPos = vec3( 0.0f );
			HitNormal = float3( 0.0f, 0.0f, 1.0f );
			SlabThick = 0.0f;
			bool ok = false;
			float bS = dot( RayO, RayD );
			float hS = bS * bS - ( dot( RayO, RayO ) - BoundR * BoundR );
			if ( hS > 0.0f )
			{
				float sh = sqrt( hS );
				float t = max( -bS - sh, 0.0f );
				float tMax = -bS + sh;
				if ( tMax > 0.0f )
				{
					for ( int i = 0; i < 12; ++i )
					{
						if ( !ok && t <= tMax )
						{
							float3 p = RayO + RayD * t;
							float3 p2 = p * p;
							float s2 = p2.x + p2.y + p2.z;
							float f  = dot( p2, p2 ) + Abc.x * s2 * s2 + Abc.y * s2 + Abc.z;
							float3 g = 2.0f * p * ( 2.0f * p2 + vec3( 2.0f * Abc.x * s2 + Abc.y ) );
							float gLen = sqrt( max( dot( g, g ), 1e-8f ) );
							float d = f / gLen;
							t += d * 0.85f;
							if ( abs( d ) < 0.002f )
							{
								HitPos = p;
								HitNormal = g / gLen;
								SlabThick = max( -2.0f * dot( p, RayD ), 0.0f );
								ok = true;
							}
						}
					}
				}
			}
			return ok;
		}
	]]
}
