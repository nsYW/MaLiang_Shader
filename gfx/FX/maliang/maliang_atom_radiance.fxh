Code
[[
	float3 MaliangAtomCoronaGlow(
		float Dist, float Warp, float CoreK, float MidK, float OutK,
		float3 CoreCol, float3 MidCol, float3 OutCol, out float EnergyOut )
	{
		float dC = abs( Dist + Warp * 0.22f );
		float dM = abs( Dist + Warp * 0.72f );
		float dO = max( Dist + Warp * 1.20f, 0.0f );
		float core = exp( -( dC * dC ) * CoreK );
		float mid  = exp( -( dM * dM ) * MidK );
		float outG = exp( -dO * OutK );
		EnergyOut = core * 1.40f + mid * 0.85f + outG * 0.55f;
		return OutCol * ( outG * 0.85f ) + MidCol * ( mid * 1.15f ) + CoreCol * ( core * 2.10f );
	}

	float3 MaliangAtomCosinePalette( float t, float3 a, float3 b, float3 c, float3 d )
	{
		return saturate( a + b * cos( 6.2831853f * ( c * t + d ) ) );
	}

	float3 MaliangAtomOpticalFlare( float2 UV, float2 LightPos, float T, float Spokes, float AnamW, float3 Tint )
	{
		float2 d = UV - LightPos;
		float r = length( d );
		float ang = MaliangSafeAtan2( d.y, d.x );
		float core = 0.018f / ( r * r + 0.018f );
		float anam = exp( -abs( d.y ) * ( 28.0f / max( AnamW, 0.2f ) ) - abs( d.x ) * 2.4f );
		float rw = abs( cos( ang * Spokes * 0.5f + T * 0.18f ) );
		float rw2 = rw * rw;
		float rw4 = rw2 * rw2;
		float starburst = ( rw4 * rw4 ) * exp( -r * 3.8f );
		float hD = ( r - 0.42f ) * 14.0f;
		float3 spec = MaliangAtomCosinePalette( r * 2.2f + ang * 0.1591549f, vec3( 0.5f ), vec3( 0.5f ), vec3( 1.0f ), float3( 0.00f, 0.33f, 0.67f ) );
		float3 ghosts = vec3( 0.0f );
		for ( int k = 1; k <= 3; ++k )
		{
			float fk = float( k );
			float gR = length( UV + LightPos * ( 0.38f * fk - 0.18f ) );
			float rK = 0.085f + 0.055f * fk;
			float dR = ( gR - rK * 1.04f ) * 22.0f;
			float dG = ( gR - rK ) * 22.0f;
			float dB = ( gR - rK * 0.96f ) * 22.0f;
			ghosts += float3( exp( -( dR * dR ) ), exp( -( dG * dG ) ), exp( -( dB * dB ) ) ) * ( 0.28f / fk );
		}
		float qMask = 1.0f - smoothstep( 0.72f, 1.0f, length( UV ) );
		return ( Tint * ( core * 1.45f + starburst * 0.95f ) + lerp( Tint, float3( 0.32f, 0.68f, 1.00f ), 0.65f ) * ( anam * 0.90f ) + spec * ( exp( -( hD * hD ) ) * 0.34f ) + ghosts ) * qMask;
	}

	void MaliangAtomAreaLightMRP(
		float3 WorldPos, float3 N, float3 V,
		float3 LightCenter, float3 LightAxis, float SphereRadius, float TubeHalfLen,
		float Alpha, out float3 OutL, out float EnergyNorm )
	{
		float3 R = reflect( -V, N );
		float3 Lseg = LightCenter - WorldPos;
		if ( TubeHalfLen > 1e-4f )
		{
			float3 L0 = Lseg - LightAxis * TubeHalfLen;
			float3 Ld = LightAxis * ( 2.0f * TubeHalfLen );
			float RdotLd = dot( R, Ld );
			float t = saturate( ( dot( R, L0 ) * RdotLd - dot( L0, Ld ) ) / max( dot( Ld, Ld ) - RdotLd * RdotLd, 1e-5f ) );
			Lseg = L0 + Ld * t;
		}
		float3 c2r = max( dot( Lseg, R ), 0.0f ) * R - Lseg;
		float3 closest = Lseg + c2r * saturate( SphereRadius / max( length( c2r ), 1e-5f ) );
		float dist = max( length( closest ), 1e-4f );
		OutL = closest / dist;
		float a = max( Alpha, 0.002f );
		float aMinor = saturate( a + SphereRadius / ( 2.0f * dist ) );
		float aMajor = saturate( a + max( SphereRadius, TubeHalfLen ) / ( 2.0f * dist ) );
		EnergyNorm = ( a * a ) / max( aMinor * aMajor, 1e-6f );
	}

	float MaliangAtomSphAO( float3 P, float3 N, float4 Sph )
	{
		float3 di = Sph.xyz - P;
		float l = max( length( di ), 1e-4f );
		float nl = dot( N, di / l );
		float h = max( l / max( Sph.w, 1e-4f ), 1.0001f );
		float h2 = h * h;
		float k2 = 1.0f - h2 * nl * nl;
		float res = max( 0.0f, nl ) / h2;
		if ( k2 > 0.0f )
		{
			float h2m1 = max( h2 - 1.0f, 1e-5f );
			float arg = clamp( -nl * sqrt( h2m1 / max( 1.0f - nl * nl, 1e-5f ) ), -1.0f, 1.0f );
			res = ( ( nl * acos( arg ) - sqrt( k2 * h2m1 ) ) / h2 + atan( sqrt( k2 / max( h2 - k2, 1e-5f ) ) ) ) * 0.31830989f;
		}
		return saturate( res );
	}

	float MaliangAtomSphSoftShadow( float3 Ro, float3 Rd, float4 Sph, float SharpK )
	{
		float3 oc = Ro - Sph.xyz;
		float b = dot( oc, Rd );
		float r = max( Sph.w, 1e-4f );
		float outV = 1.0f;
		if ( b >= 0.0f )
		{
			outV = smoothstep( r * 0.85f, r * 1.05f, length( oc ) );
		}
		else
		{
			float t = -b;
			float dPerp = sqrt( max( dot( oc, oc ) - b * b, 0.0f ) );
			float pen = max( t / max( SharpK, 0.25f ), 1e-4f );
			outV = smoothstep( r - pen, r + pen, dPerp );
		}
		return outV;
	}

	float MaliangAtomCapSoftShadow( float3 Ro, float3 Rd, float3 A, float3 B, float R, float SharpK )
	{
		float3 u = B - A;
		float3 w = Ro - A;
		float a = max( dot( u, u ), 1e-5f );
		float b = dot( u, Rd );
		float d = dot( w, Rd );
		float e = dot( w, u );
		float denom = a - b * b;
		float s = ( denom > 1e-5f ) ? saturate( ( e - b * d ) / denom ) : saturate( e / a );
		if ( s * b - d < 0.0f ) { s = saturate( e / a ); }
		return MaliangAtomSphSoftShadow( Ro, Rd, float4( A + u * s, R ), SharpK );
	}

	float2 MaliangAtomBodyAnalyticAOShadow( float3 LocalP, float3 LocalN, float3 LocalL, float IsHeadSpace, float SharpK )
	{
		float bs = max( ML_CFG_BODY_SCALE, 0.25f );
		float yOff = ( IsHeadSpace > 0.5f ) ? ( -156.0f * bs ) : 0.0f;
		float3 P = LocalP - float3( 0.0f, yOff, 0.0f );
		float4 headSph = float4( 0.0f, 156.0f * bs, -2.0f * bs, 11.5f * bs );
		float3 torsoA = float3( 0.0f, 74.0f * bs, 0.0f );
		float3 torsoB = float3( 0.0f, 136.0f * bs, 0.0f );
		float torsoR = 14.5f * bs;
		float aoH = MaliangAtomSphAO( P, LocalN, headSph );
		float tC = saturate( ( P.y - torsoA.y ) / max( torsoB.y - torsoA.y, 1e-4f ) );
		float aoT = MaliangAtomSphAO( P, LocalN, float4( lerp( torsoA, torsoB, tC ), torsoR ) );
		float shH = MaliangAtomSphSoftShadow( P, LocalL, headSph, SharpK );
		float shT = MaliangAtomCapSoftShadow( P, LocalL, torsoA, torsoB, torsoR, SharpK );
		return float2( saturate( 1.0f - max( aoH, aoT ) ), min( shH, shT ) );
	}

	float3 MaliangAtomFfxCAS5( float3 cE, float3 cB, float3 cD, float3 cF, float3 cH, float Sharpness )
	{
		float3 mn = min( cE, min( min( cB, cD ), min( cF, cH ) ) );
		float3 mx = max( cE, max( max( cB, cD ), max( cF, cH ) ) );
		float3 amp = sqrt( saturate( min( mn, vec3( 1.0f ) - mx ) / max( mx, vec3( 1e-4f ) ) ) );
		float peak = -1.0f / lerp( 8.0f, 5.0f, saturate( Sharpness ) );
		float3 w = amp * peak;
		float3 denom = max( vec3( 1.0f ) + 4.0f * w, vec3( 1e-4f ) );
		return saturate( ( cE + ( cB + cD + cF + cH ) * w ) / denom );
	}

	float3 MaliangAtomPeakGlow( float3 Albedo, float Boost )
	{
		float peak = max( Albedo.r, max( Albedo.g, Albedo.b ) );
		return lerp( Albedo, Albedo / max( peak, 1e-3f ), saturate( Boost ) );
	}
]]

PixelShader =
{
	Code
	[[
		float3 MaliangAtomPocketUniverse(
			float3 LocalP, float3 N, float3 V, float2 PixelPos,
			float Time, float FoldParam, float StepLen, float3 NearCol, float3 DeepCol )
		{
			float3 rd = refract( -V, N, 0.72f );
			if ( dot( rd, rd ) < 1e-4f ) { rd = -V; }
			float jitter = MaliangIGN( PixelPos );
			float3 rad = vec3( 0.0f );
			float trans = 1.0f;
			float3 drift = float3( sin( MaliangWrapPhase( Time, 0.027f ) ) * 0.25f, cos( MaliangWrapPhase( Time, 0.021f ) ) * 0.25f, frac( Time * 0.045f ) * 2.0f );
			float tExit = max( -2.0f * dot( LocalP, rd ), 0.45f );
			float stepActual = min( StepLen, tExit * 0.125f );
			for ( int i = 0; i < 8; ++i )
			{
				float t = ( float( i ) + jitter ) * stepActual;
				if ( t > tExit ) { break; }
				float3 p = ( LocalP + rd * t ) * 0.65f + drift;
				float3 q = abs( frac( p * 0.5f + vec3( 0.5f ) ) - vec3( 0.5f ) ) * 2.0f;
				float acc = 0.0f;
				float prevL = 0.0f;
				for ( int j = 0; j < 3; ++j )
				{
					float l2 = max( dot( q, q ), 0.08f );
					q = abs( q ) / l2 - vec3( FoldParam );
					float l = sqrt( dot( q, q ) );
					acc += abs( l - prevL );
					prevL = l;
				}
				float dens = saturate( ( acc - 2.2f ) * 0.28f );
				float star = smoothstep( 5.6f, 8.2f, acc );
				float3 sliceCol = lerp( NearCol, DeepCol, float( i ) * 0.142857f ) * ( dens * 0.85f ) + vec3( star * 1.45f );
				rad += sliceCol * trans * 0.34f;
				trans *= exp( -dens * 0.48f );
			}
			return rad;
		}
	]]
}
