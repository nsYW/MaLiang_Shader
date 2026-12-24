Code
[[
	float MaliangAtomHGPhase( float CosTheta, float gFwd, float gBack, float FwdWeight )
	{
		float c = clamp( CosTheta, -1.0f, 1.0f );
		float gf = clamp( gFwd, 0.0f, 0.92f );
		float gb = clamp( gBack, -0.85f, 0.0f );
		float dF = max( 1.0f + gf * gf - 2.0f * gf * c, 0.04f );
		float dB = max( 1.0f + gb * gb - 2.0f * gb * c, 0.04f );
		float pF = ( 1.0f - gf * gf ) / ( 12.5663706f * dF * sqrt( dF ) );
		float pB = ( 1.0f - gb * gb ) / ( 12.5663706f * dB * sqrt( dB ) );
		return lerp( pB, pF, saturate( FwdWeight ) );
	}

	float3 MaliangAtomMetalFresnel( float3 BaseCol, float3 EdgeTint, float CosTheta )
	{
		float3 r = clamp( BaseCol, vec3( 0.002f ), vec3( 0.994f ) );
		float3 g = saturate( EdgeTint );
		float3 sqrtR = sqrt( r );
		float3 nMin = ( vec3( 1.0f ) - r ) / ( vec3( 1.0f ) + r );
		float3 nMax = ( vec3( 1.0f ) + sqrtR ) / max( vec3( 1.0f ) - sqrtR, vec3( 0.01f ) );
		float3 n = lerp( nMax, nMin, g );
		float3 np1 = n + vec3( 1.0f );
		float3 nm1 = n - vec3( 1.0f );
		float3 k2 = max( ( r * ( np1 * np1 ) - ( nm1 * nm1 ) ) / max( vec3( 1.0f ) - r, vec3( 0.005f ) ), vec3( 0.0f ) );
		float c = saturate( CosTheta );
		float c2 = c * c;
		float3 nk2 = n * n + k2;
		float3 nc2 = ( 2.0f * c ) * n;
		float3 rs = ( nk2 - nc2 + vec3( c2 ) ) / max( nk2 + nc2 + vec3( c2 ), vec3( 1e-4f ) );
		float3 rp = ( nk2 * c2 - nc2 + vec3( 1.0f ) ) / max( nk2 * c2 + nc2 + vec3( 1.0f ), vec3( 1e-4f ) );
		return saturate( 0.5f * ( rs + rp ) );
	}

	float3 MaliangAtomMetalF82( float3 F0, float3 F82Tint, float CosTheta )
	{
		float mu = saturate( CosTheta );
		float oneMinusMu = 1.0f - mu;
		float p2 = oneMinusMu * oneMinusMu;
		float p5 = p2 * p2 * oneMinusMu;
		float3 Fsch = F0 + ( vec3( 1.0f ) - F0 ) * p5;
		float muBar = 0.14285714f;
		float omBar = 1.0f - muBar;
		float omBar5 = omBar * omBar * omBar * omBar * omBar;
		float3 FschBar = F0 + ( vec3( 1.0f ) - F0 ) * omBar5;
		float3 b = ( FschBar * ( vec3( 1.0f ) - saturate( F82Tint ) ) ) / ( muBar * omBar5 * omBar );
		return saturate( Fsch - b * ( mu * p5 * oneMinusMu ) );
	}

	float MaliangAtomShadowTerminator( float3 GeoN, float3 ShadeN, float3 L, float BumpStrength )
	{
		float cosG = dot( GeoN, L );
		float cosS = dot( ShadeN, L );
		float outG = 0.0f;
		if ( cosG > 0.0f && cosS > 0.0f )
		{
			float cosGS = clamp( dot( GeoN, ShadeN ), 0.333333f, 1.0f );
			float g = saturate( cosG / max( cosS * cosGS, 1e-5f ) );
			outG = ( -g * g + g + 1.0f ) * g;
			if ( BumpStrength > 0.01f )
			{
				float alpha2 = saturate( 0.125f * ( 1.0f - cosGS * cosGS ) / ( cosGS * cosGS ) );
				float gSony = ( 2.0f * cosG ) / max( cosG + sqrt( cosG * cosG + alpha2 * ( 1.0f - cosG * cosG ) ), 1e-5f );
				outG *= lerp( 1.0f, gSony, saturate( BumpStrength ) );
			}
		}
		return outG;
	}

	float MaliangAtomAnisoGGX(
		float3 N, float3 T, float3 B, float3 V, float3 L, float3 H,
		float NdotV, float NdotL, float Alpha, float Aniso )
	{
		float at = max( Alpha * ( 1.0f + Aniso ), 0.02f );
		float ab = max( Alpha * ( 1.0f - Aniso ), 0.02f );
		float NdotH = saturate( dot( N, H ) );
		float TdotH = dot( T, H );
		float BdotH = dot( B, H );
		float a2 = at * ab;
		float3 v = float3( ab * TdotH, at * BdotH, a2 * NdotH );
		float w2 = a2 / max( dot( v, v ), 1e-6f );
		float D = min( a2 * w2 * w2 * 0.31830989f, 16384.0f );
		float lambdaV = NdotL * length( float3( at * dot( T, V ), ab * dot( B, V ), NdotV ) );
		float lambdaL = NdotV * length( float3( at * dot( T, L ), ab * dot( B, L ), NdotL ) );
		float Vis = 0.5f / max( lambdaV + lambdaL, 1e-4f );
		return D * Vis;
	}

	float MaliangAtomSheenLTC( float3 N, float3 V, float3 L, float Roughness, out float DirAlbedo )
	{
		float x = clamp( dot( N, V ), 1e-4f, 1.0f );
		float y = clamp( Roughness, 0.07f, 1.0f );
		float y2 = y * y;
		float s = y * ( 0.0206607f + 1.58491f * y ) / ( 0.0379424f + y * ( 1.32227f + y ) );
		float m = y * ( -0.193854f + y * ( -1.14885f + y * ( 1.7932f - 0.95943f * y2 ) ) ) / ( 0.046391f + y );
		float o = y * ( 0.000654023f + ( -0.0207818f + 0.119681f * y ) * y ) / ( 1.26264f + y * ( -1.92021f + y ) );
		float z = ( x - m ) / max( s, 1e-4f );
		DirAlbedo = saturate( exp( -0.5f * z * z ) * ( 0.39894228f / max( s, 1e-4f ) ) + o );

		float aInv = ( 2.58126f * x + 0.813703f * y ) * y / ( 1.0f + 0.310327f * x * x + 2.60994f * x * y );
		float bInv = sqrt( max( 1.0f - x, 0.0f ) ) * ( y - 1.0f ) * ( y2 * y )
			/ ( 0.0000254053f + 1.71228f * x - 1.71506f * x * y + 1.34174f * y2 );
		float3 up = ( abs( N.z ) < 0.999f ) ? float3( 0.0f, 0.0f, 1.0f ) : float3( 1.0f, 0.0f, 0.0f );
		float3 T1 = MaliangSafeNormalize( V - N * x, MaliangSafeNormalize( cross( N, up ), float3( 1.0f, 0.0f, 0.0f ) ) );
		float3 T2 = cross( N, T1 );
		float3 lLoc = float3( dot( L, T1 ), dot( L, T2 ), dot( L, N ) );
		float outS = 0.0f;
		if ( lLoc.z > 0.0f )
		{
			float3 w = float3( aInv * lLoc.x + bInv * lLoc.z, aInv * lLoc.y, lLoc.z );
			float w2 = max( dot( w, w ), 1e-6f );
			outS = DirAlbedo * max( w.z, 0.0f ) * ( aInv * aInv ) / ( 3.14159265f * w2 * w2 );
		}
		return outS;
	}

	float MaliangAtomSGGXMicroflake( float3 AxisU, float3 V, float3 L, float Alpha, float FiberMix )
	{
		float a = clamp( Alpha, 0.03f, 1.0f );
		float a2 = a * a;
		float fm = saturate( FiberMix );
		float lamPar = lerp( 1.0f, a2, fm );
		float lamPerp = lerp( a2, 1.0f, fm );
		float sqrtLamPar = sqrt( lamPar );
		float3 H = V + L;
		float hLen2 = dot( H, H );
		float outV = 0.0f;
		if ( hLen2 > 1e-8f )
		{
			H *= rsqrt( hLen2 );
			float uh2 = dot( AxisU, H ); uh2 *= uh2;
			float ul2 = dot( AxisU, L ); ul2 *= ul2;
			float uv2 = dot( AxisU, V ); uv2 *= uv2;
			float q = uh2 / lamPar + ( 1.0f - uh2 ) / lamPerp;
			float D = 1.0f / ( 3.14159265f * sqrtLamPar * lamPerp * q * q + 1e-5f );
			float sigL = sqrt( max( lamPar * ul2 + lamPerp * ( 1.0f - ul2 ), 1e-5f ) );
			float sigV = sqrt( max( lamPar * uv2 + lamPerp * ( 1.0f - uv2 ), 1e-5f ) );
			float om = 1.0f - saturate( dot( V, H ) );
			float om2 = om * om;
			float fFib = 0.045f + 0.955f * ( om2 * om2 * om );
			outV = ( D * fFib ) / ( 4.0f * ( sigL + sigV ) );
		}
		return outV;
	}

	float3 MaliangAtomDiffractionGrating(
		float3 N, float3 T, float3 B, float3 L, float3 V,
		float PitchUm, float CrossLattice, float Roughness )
	{
		float3 h = L + V;
		float u = abs( dot( h, T ) );
		float v = abs( dot( h, B ) );
		float d = max( PitchUm, 0.45f );
		float3 cRGB = float3( 0.735f, 0.471f, 0.206f );
		float3 acc = vec3( 0.0f );
		for ( int m = 1; m <= 4; ++m )
		{
			float fm = float( m );
			float invOrd = 1.0f / ( fm * sqrt( fm ) );
			float lam1 = ( d * u ) / fm;
			float3 b1 = 4.2f * ( vec3( ( lam1 - 0.38f ) * 2.9411765f ) - cRGB );
			acc += max( vec3( 0.0f ), vec3( 1.0f ) - b1 * b1 ) * ( ( 0.24f / max( lam1 * lam1, 0.14f ) ) * invOrd );
			if ( CrossLattice > 0.01f )
			{
				float lam2 = ( d * v ) / fm;
				float3 b2 = 4.2f * ( vec3( ( lam2 - 0.38f ) * 2.9411765f ) - cRGB );
				acc += max( vec3( 0.0f ), vec3( 1.0f ) - b2 * b2 ) * ( ( 0.24f / max( lam2 * lam2, 0.14f ) ) * invOrd * CrossLattice );
			}
		}
		return acc * ( saturate( dot( N, L ) ) * exp( -Roughness * Roughness * 4.5f ) );
	}

	void MaliangAtomCauchyDispersion(
		float3 V, float3 N, float IorD, float AbbeVd,
		out float3 F0_RGB, out float3 RefrR, out float3 RefrG, out float3 RefrB )
	{
		float nd = max( IorD, 1.02f );
		float invVd = ( nd - 1.0f ) / max( AbbeVd, 5.0f );
		float3 nRGB = max( vec3( 1.01f ), vec3( nd ) + invVd * float3( -0.277112f, 0.333447f, 0.957732f ) );
		float3 r0 = ( nRGB - vec3( 1.0f ) ) / ( nRGB + vec3( 1.0f ) );
		F0_RGB = r0 * r0;
		float3 eta = vec3( 1.0f ) / nRGB;
		float c1 = saturate( dot( N, V ) );
		float s2 = max( 1.0f - c1 * c1, 0.0f );
		float3 c2 = sqrt( max( vec3( 0.0f ), vec3( 1.0f ) - eta * eta * s2 ) );
		RefrR = MaliangSafeNormalize( -V * eta.r + N * ( eta.r * c1 - c2.r ), -V );
		RefrG = MaliangSafeNormalize( -V * eta.g + N * ( eta.g * c1 - c2.g ), -V );
		RefrB = MaliangSafeNormalize( -V * eta.b + N * ( eta.b * c1 - c2.b ), -V );
	}

	float3 MaliangAtomEvalSensRGB( float OpdNm, float3 Shift )
	{
		float p = 6.2831853f * OpdNm * 1e-3f;
		float p2 = p * p;
		float3 xyz = float3( 0.846590f, 1.000222f, 1.001122f )
			* cos( float3( 1.6810f, 1.7953f, 2.2084f ) * p + Shift )
			* exp( -float3( 4.3278e-3f, 9.3046e-3f, 6.6121e-3f ) * p2 );
		xyz.x += 0.153868f * cos( 2.2399f * p + Shift.x ) * exp( -4.5282e-3f * p2 );
		return float3(
			dot( float3(  3.2404542f, -1.5371385f, -0.4985314f ), xyz ),
			dot( float3( -0.9692660f,  1.8760108f,  0.0415560f ), xyz ),
			dot( float3(  0.0556434f, -0.2040259f,  1.0572252f ), xyz ) );
	}

	float3 MaliangAtomAiryThinFilmRGB( float CosTheta1, float FilmIor, float ThickNm, float3 BaseF0 )
	{
		float eta2 = lerp( 1.0f, max( FilmIor, 1.01f ), smoothstep( 0.0f, 30.0f, ThickNm ) );
		float cosT2Sq = 1.0f - ( 1.0f - CosTheta1 * CosTheta1 ) / ( eta2 * eta2 );
		float3 outI = vec3( 1.0f );
		if ( cosT2Sq > 0.0f )
		{
			float cosT2 = sqrt( cosT2Sq );
			float opd = 2.0f * eta2 * ThickNm * cosT2;
			float3 sF0 = sqrt( clamp( BaseF0, vec3( 0.0f ), vec3( 0.996f ) ) );
			float3 baseIor = ( vec3( 1.0f ) + sF0 ) / max( vec3( 1.0f ) - sF0, vec3( 1e-4f ) );
			float3 phi = vec3( 3.14159265f ) + step( baseIor, vec3( eta2 ) ) * 3.14159265f;
			float f12 = ( eta2 - 1.0f ) / ( eta2 + 1.0f ); f12 *= f12;
			float t1 = 1.0f - saturate( CosTheta1 ); float t1p5 = t1 * t1 * t1 * t1 * t1;
			float R12 = f12 + ( 1.0f - f12 ) * t1p5;
			float T121 = 1.0f - R12;
			float3 f23 = ( baseIor - vec3( eta2 ) ) / ( baseIor + vec3( eta2 ) ); f23 *= f23;
			float t2 = 1.0f - cosT2; float t2p5 = t2 * t2 * t2 * t2 * t2;
			float3 R23 = f23 + ( vec3( 1.0f ) - f23 ) * t2p5;
			float3 R123 = clamp( R12 * R23, vec3( 1e-5f ), vec3( 0.9999f ) );
			float3 r123 = sqrt( R123 );
			float3 Rs = ( T121 * T121 ) * R23 / ( vec3( 1.0f ) - R123 );
			float3 Cm = Rs - vec3( T121 );
			float3 I = vec3( R12 ) + Rs;
			Cm *= r123; I += Cm * ( 2.0f * MaliangAtomEvalSensRGB( opd, phi ) );
			Cm *= r123; I += Cm * ( 2.0f * MaliangAtomEvalSensRGB( 2.0f * opd, 2.0f * phi ) );
			outI = max( I, vec3( 0.0f ) );
		}
		return outI;
	}

	float3 MaliangAtomCelTerminator(
		float3 N, float3 L, float3 V, float ShadowTerm, float Thresh, float Feather,
		float3 ShadowTint, float3 SssTint, float RingHeight, float RingShift,
		out float3 SpecRimOut )
	{
		float rawNL = dot( N, L );
		float litCoord = saturate( min( rawNL * 0.5f + 0.5f, lerp( 0.32f, 1.0f, saturate( ShadowTerm ) ) ) );
		float fw = max( Feather, 0.01f );
		float celBand = smoothstep( Thresh - fw, Thresh + fw, litCoord );
		float dTerm = ( litCoord - ( Thresh - fw * 0.35f ) ) / max( fw * 2.4f, 0.03f );
		float sssBand = exp( -( dTerm * dTerm ) ) * lerp( 0.28f, 1.0f, saturate( ShadowTerm ) );
		float ndv = saturate( dot( N, V ) );
		float iv = 1.0f - ndv;
		float rimMask = smoothstep( 0.34f, 0.62f, iv * iv * iv ) * smoothstep( -0.25f, 0.45f, rawNL );
		float3 upRef = ( abs( V.y ) > 0.98f ) ? float3( 0.0f, 0.0f, 1.0f ) : float3( 0.0f, 1.0f, 0.0f );
		float3 camUp = cross( V, MaliangSafeNormalize( cross( upRef, V ), float3( 1.0f, 0.0f, 0.0f ) ) );
		float ringD = abs( dot( N, camUp ) - RingHeight + RingShift );
		float angelRing = ( 1.0f - smoothstep( 0.06f, 0.14f, ringD ) ) * smoothstep( 0.18f, 0.55f, ndv ) * ( 0.35f + 0.65f * celBand );
		SpecRimOut = lerp( vec3( 1.0f ), SssTint, 0.30f ) * ( rimMask * 0.72f + angelRing * 0.85f );
		return lerp( ShadowTint, vec3( 1.0f ), celBand ) + SssTint * ( sssBand * 0.45f );
	}

	float MaliangAtomHalftoneDot( float2 p, float c, float s, float ink, float fw, float hatchMix )
	{
		float2 rp = float2( p.x * c - p.y * s, p.x * s + p.y * c );
		float2 cell = frac( rp ) - vec2( 0.5f );
		float d = lerp( length( cell ), abs( cell.y ), saturate( hatchMix ) );
		float rad = lerp( 0.68f * sqrt( saturate( ink ) ), 0.50f * saturate( ink ), saturate( hatchMix ) );
		float cov = 1.0f - smoothstep( max( rad - fw * 0.5f, 0.0f ), rad + fw * 0.5f, d );
		return lerp( cov, saturate( ink ), smoothstep( 0.35f, 0.95f, fw ) );
	}

	float3 MaliangAtomCMYKHalftone( float3 LinearRGB, float2 UV, float Freq, float Footprint, float HatchMix )
	{
		float3 col = saturate( LinearRGB );
		float k = 1.0f - max( col.r, max( col.g, col.b ) );
		float invK = 1.0f / max( 1.0f - k, 1e-4f );
		float3 cmy = saturate( ( vec3( 1.0f ) - col - vec3( k ) ) * invK );
		float2 p = UV * Freq;
		float fw = max( Footprint * Freq, 0.015f );
		float cS = MaliangAtomHalftoneDot( p, 0.9659258f, 0.2588190f, cmy.x, fw, HatchMix );
		float mS = MaliangAtomHalftoneDot( p, 0.2588190f, 0.9659258f, cmy.y, fw, HatchMix );
		float yS = MaliangAtomHalftoneDot( p, 1.0000000f, 0.0000000f, cmy.z, fw, HatchMix );
		float kS = MaliangAtomHalftoneDot( p, 0.7071068f, 0.7071068f, k,     fw, HatchMix );
		return float3( 0.95f, 0.93f, 0.88f ) * ( vec3( 1.0f ) - float3( cS, mS, yS ) ) * ( 1.0f - kS );
	}
]]

PixelShader =
{
	Code
	[[
		float3 MaliangAtomFiberChiang(
			float3 N, float3 StrandDir, float3 V, float3 KeyDir, float3 KeyCol, float3 DiffIBL,
			float3 BaseRGB, float Roughness, float ShiftNoise, float RootAO, float ShadowTerm,
			float SpecAO, float MicroAO, float NdotV )
		{
			float3 T_R   = MaliangSafeNormalize( StrandDir + N * ( -0.09f + ShiftNoise ), StrandDir );
			float3 T_TT  = MaliangSafeNormalize( StrandDir + N * (  0.045f + ShiftNoise * 0.90f ), StrandDir );
			float3 T_TRT = MaliangSafeNormalize( StrandDir + N * (  0.16f + ShiftNoise * 0.85f ), StrandDir );
			float3 H = MaliangSafeNormalize( V + KeyDir, N );
			float NoL = saturate( dot( N, KeyDir ) );
			float TdHR = dot( T_R, H );
			float TdHTT = dot( T_TT, H );
			float TdHT = dot( T_TRT, H );
			float SinR = sqrt( saturate( 1.0f - TdHR * TdHR ) );
			float SinTT = sqrt( saturate( 1.0f - TdHTT * TdHTT ) );
			float SinT = sqrt( saturate( 1.0f - TdHT * TdHT ) );

			float Smooth = saturate( 1.0f - Roughness );
			float SpecR   = MaliangSafePow( SinR, lerp( 56.0f, 160.0f, Smooth ) );
			float SpecTRT = MaliangSafePow( SinT, lerp( 22.0f, 64.0f, Smooth ) );
			float SpecTT  = MaliangSafePow( SinTT, lerp( 12.0f, 34.0f, Smooth ) );

			float BackCone = saturate( dot( -KeyDir, V ) * 0.5f + 0.5f );
			float ForwardTT = ( BackCone * BackCone * BackCone ) * SpecTT * saturate( 1.0f - NdotV * 0.55f );
			float DualScatter = saturate( 0.35f + 0.65f * BackCone ) * ( 1.0f - NdotV ) * ( 1.0f - NdotV );

			float g = 1.0f - NdotV;
			float g2 = g * g;
			float F_hair = 0.046f + 0.16f * ( g2 * g2 * g );
			float KeyPeak = max( KeyCol.r, max( KeyCol.g, KeyCol.b ) );
			float3 SafeKey = KeyCol / ( 1.0f + KeyPeak * 0.25f );

			float3 ColR   = float3( 0.96f, 0.95f, 0.93f );
			float3 ColTRT = BaseRGB * ( 0.85f + BaseRGB * 1.60f );
			float3 ColTT  = sqrt( max( BaseRGB, vec3( 0.01f ) ) ) * ( 0.55f + 0.75f * BaseRGB );

			float ttW = saturate( ML_CFG_HAIR_TT_SCATTER );
			float3 DirectR_TRT = ( ColR * ( SpecR * 0.26f ) + ColTRT * ( SpecTRT * 0.42f ) ) * SafeKey * ( F_hair * NoL * ShadowTerm * SpecAO * RootAO );
			float3 DirectTT = ColTT * SafeKey * ( ( ForwardTT * 0.52f + DualScatter * 0.18f ) * ttW * lerp( 0.45f, 1.0f, ShadowTerm ) * RootAO );
			float3 RimSheen = DiffIBL * BaseRGB * ( g2 * ( 0.22f + 0.14f * ttW ) * MicroAO * RootAO );
			return DirectR_TRT + DirectTT + RimSheen;
		}

		void MaliangAtomWeingartenTensor(
			float3 WorldPos, float3 N, float3 T, float3 B,
			float2 BaseAlpha, float MaxVar,
			out float MeanH, out float GaussK, out float2 FilteredAlpha )
		{
			float3 dPdx = ddx_fine( WorldPos );
			float3 dPdy = ddy_fine( WorldPos );
			float3 dNdx = ddx_fine( N );
			float3 dNdy = ddy_fine( N );
			float E = dot( dPdx, dPdx );
			float F = dot( dPdx, dPdy );
			float G = dot( dPdy, dPdy );
			float detI = E * G - F * F;
			float invDet = ( detI > 1e-8f ) ? ( 1.0f / detI ) : 0.0f;
			float L  = dot( dNdx, dPdx );
			float M  = 0.5f * ( dot( dNdx, dPdy ) + dot( dNdy, dPdx ) );
			float N2 = dot( dNdy, dPdy );
			MeanH  = 0.5f * ( E * N2 - 2.0f * F * M + G * L ) * invDet;
			GaussK = ( L * N2 - M * M ) * invDet;
			float2 jT = float2( dot( dNdx, T ), dot( dNdy, T ) );
			float2 jB = float2( dot( dNdx, B ), dot( dNdy, B ) );
			float2 varTB = min( float2( dot( jT, jT ), dot( jB, jB ) ) * 0.31830989f, vec2( MaxVar ) );
			FilteredAlpha = sqrt( saturate( BaseAlpha * BaseAlpha + varTB ) );
		}

		void MaliangDodecaPlane( float3 Ro, float3 Rd, float R, float3 PlN, inout float OutT, inout float3 OutN )
		{
			float vn = dot( Rd, PlN );
			float s = ( vn >= 0.0f ) ? 1.0f : -1.0f;
			float t = ( R - s * dot( Ro, PlN ) ) / max( abs( vn ), 1e-5f );
			if ( t > 1e-4f && t < OutT )
			{
				OutT = t;
				OutN = PlN * s;
			}
		}

		void MaliangDodecaExit( float3 Ro, float3 Rd, float R, out float OutT, out float3 OutN )
		{
			float a = 0.52573111f;
			float b = 0.85065081f;
			OutT = 1e4f;
			OutN = Rd;
			MaliangDodecaPlane( Ro, Rd, R, float3( 0.0f,  a,  b ), OutT, OutN );
			MaliangDodecaPlane( Ro, Rd, R, float3( 0.0f, -a,  b ), OutT, OutN );
			MaliangDodecaPlane( Ro, Rd, R, float3(  a,  b, 0.0f ), OutT, OutN );
			MaliangDodecaPlane( Ro, Rd, R, float3( -a,  b, 0.0f ), OutT, OutN );
			MaliangDodecaPlane( Ro, Rd, R, float3(  b, 0.0f,  a ), OutT, OutN );
			MaliangDodecaPlane( Ro, Rd, R, float3(  b, 0.0f, -a ), OutT, OutN );
		}

		void MaliangAtomConvexGemTrace(
			float3 LocalP, float3 N, float3 V, float GemRadius, float CauchyA, float CauchyB, float3 SigmaAbs,
			out float3 DirR, out float3 DirG, out float3 DirB, out float3 BeerTrans )
		{
			float3 ior = vec3( CauchyA ) + vec3( CauchyB ) * float3( 2.32164f, 3.35317f, 4.23203f );
			float3 p = LocalP;
			float3 r = refract( -V, N, 1.0f / ior.g );
			if ( dot( r, r ) < 1e-4f ) { r = -V; }
			float t1, t2;
			float3 n1, n2;
			MaliangDodecaExit( p, r, max( GemRadius, 1e-3f ), t1, n1 );
			p += r * t1;
			float3 e1 = refract( r, -n1, ior.g );
			float pathLen = t1;
			float3 exitN = n1;
			if ( dot( e1, e1 ) < 1e-4f )
			{
				r = reflect( r, -n1 );
				MaliangDodecaExit( p, r, max( GemRadius, 1e-3f ), t2, n2 );
				pathLen += t2;
				exitN = n2;
			}
			DirR = refract( r, -exitN, ior.r ); if ( dot( DirR, DirR ) < 1e-4f ) { DirR = reflect( r, -exitN ); }
			DirG = refract( r, -exitN, ior.g ); if ( dot( DirG, DirG ) < 1e-4f ) { DirG = reflect( r, -exitN ); }
			DirB = refract( r, -exitN, ior.b ); if ( dot( DirB, DirB ) < 1e-4f ) { DirB = reflect( r, -exitN ); }
			BeerTrans = exp( -SigmaAbs * pathLen );
		}
	]]
}
