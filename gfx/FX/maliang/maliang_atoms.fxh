Code
[[
	float MaliangAtomBoxFilterPulse( float x, float Width, float Footprint )
	{
		float w = saturate( Width );
		float fw = clamp( Footprint, 1e-4f, 64.0f );
		float a = x - fw * 0.5f;
		float b = x + fw * 0.5f;
		float ia = floor( a ) * w + min( frac( a ), w );
		float ib = floor( b ) * w + min( frac( b ), w );
		return saturate( ( ib - ia ) / fw );
	}

	float MaliangAtomBoundaryErode( float Mask, float Noise, float Strength )
	{
		float m = saturate( Mask );
		float boundary = saturate( 4.0f * m * ( 1.0f - m ) );
		return saturate( m + ( Noise - 0.5f ) * boundary * Strength );
	}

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

	float3 MaliangAtomCoronaGlow(
		float  Dist,
		float  Warp,
		float  CoreK,
		float  MidK,
		float  OutK,
		float3 CoreCol,
		float3 MidCol,
		float3 OutCol,
		out float EnergyOut )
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
]]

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

		void MaliangAtomWetness(
			float  WetMask,
			float  Metalness,
			inout float3 Albedo,
			inout float  Roughness,
			inout float  SpecRaw,
			out float    CoatWeight,
			out float    CoatRough )
		{
			float w = saturate( WetMask );
			float Porosity = saturate( ( 1.0f - Metalness ) * smoothstep( 0.25f, 0.85f, Roughness ) );
			float3 WetDark = pow( max( Albedo, vec3( 0.002f ) ), vec3( 1.55f ) );
			Albedo = lerp( Albedo, WetDark, w * Porosity * 0.72f );
			Roughness = lerp( Roughness, min( Roughness, 0.12f ), w * 0.78f );
			SpecRaw = lerp( SpecRaw, max( SpecRaw, 0.24f ), w * ( 1.0f - Metalness ) );
			CoatWeight = w * 0.72f;
			CoatRough = lerp( 0.14f, 0.06f, w );
		}

		float3 MaliangAtomFiberChiang(
			float3 N,
			float3 StrandDir,
			float3 V,
			float3 KeyDir,
			float3 KeyCol,
			float3 DiffIBL,
			float3 BaseRGB,
			float  Roughness,
			float  ShiftNoise,
			float  RootAO,
			float  ShadowTerm,
			float  SpecAO,
			float  MicroAO,
			float  NdotV )
		{
			float3 T_R   = MaliangSafeNormalize( StrandDir + N * ( -0.10f + ShiftNoise ), StrandDir );
			float3 T_TRT = MaliangSafeNormalize( StrandDir + N * (  0.14f + ShiftNoise * 0.85f ), StrandDir );
			float3 H = MaliangSafeNormalize( V + KeyDir, N );
			float NoL = saturate( dot( N, KeyDir ) );
			float TdHR = dot( T_R, H );
			float TdHT = dot( T_TRT, H );
			float SinR = sqrt( saturate( 1.0f - TdHR * TdHR ) );
			float SinT = sqrt( saturate( 1.0f - TdHT * TdHT ) );

			float Smooth = saturate( 1.0f - Roughness );
			float SpecR   = pow( SinR, lerp( 56.0f, 160.0f, Smooth ) );
			float SpecTRT = pow( SinT, lerp( 22.0f, 64.0f, Smooth ) );
			float SpecTT  = pow( SinT, lerp( 12.0f, 34.0f, Smooth ) );

			float BackCone = saturate( dot( -KeyDir, V ) * 0.5f + 0.5f );
			float ForwardTT = ( BackCone * BackCone * BackCone ) * SpecTT * saturate( 1.0f - NdotV * 0.55f );
			float DualScatter = saturate( 0.35f + 0.65f * BackCone ) * ( 1.0f - NdotV ) * ( 1.0f - NdotV );

			float g = 1.0f - NdotV;
			float g2 = g * g;
			float F_hair = 0.038f + 0.14f * ( g2 * g2 * g );
			float KeyPeak = max( KeyCol.r, max( KeyCol.g, KeyCol.b ) );
			float3 SafeKey = KeyCol / ( 1.0f + KeyPeak * 0.25f );
			float HairLum = max( dot( BaseRGB, float3( 0.2126f, 0.7152f, 0.0722f ) ), 0.005f );
			float DarkDamp = lerp( 0.35f, 1.0f, smoothstep( 0.01f, 0.22f, HairLum ) );

			float3 ColR   = lerp( BaseRGB * 0.65f + vec3( 0.35f ), vec3( 0.92f ), 0.35f ) * DarkDamp;
			float3 ColTRT = BaseRGB * ( 0.85f + BaseRGB * 1.60f );
			float3 ColTT  = sqrt( max( BaseRGB, vec3( 0.01f ) ) ) * ( 0.55f + 0.75f * BaseRGB );

			float ttW = saturate( ML_CFG_HAIR_TT_SCATTER );
			float3 DirectR_TRT = ( ColR * ( SpecR * 0.26f ) + ColTRT * ( SpecTRT * 0.42f ) ) * SafeKey * ( F_hair * NoL * ShadowTerm * SpecAO * RootAO );
			float3 DirectTT = ColTT * SafeKey * ( ( ForwardTT * 0.52f + DualScatter * 0.18f ) * ttW * lerp( 0.45f, 1.0f, ShadowTerm ) * RootAO );
			float3 RimSheen = DiffIBL * BaseRGB * ( g2 * ( 0.22f + 0.14f * ttW ) * MicroAO * RootAO );
			return DirectR_TRT + DirectTT + RimSheen;
		}

		float MaliangAtomSeamGridAA( float2 UV, float2 dUVdx, float2 dUVdy, float2 Scale, float LineW )
		{
			float2 p = UV * Scale;
			float2 fp = ( abs( dUVdx ) + abs( dUVdy ) ) * Scale;
			float cx = MaliangAtomBoxFilterPulse( p.x, LineW, fp.x );
			float cy = MaliangAtomBoxFilterPulse( p.y, LineW, fp.y );
			return 1.0f - ( 1.0f - cx ) * ( 1.0f - cy );
		}

		void MaliangAtomRayPlaneDiff(
			float3 RayDir,
			float3 RayDX,
			float3 RayDY,
			float3 PlaneN,
			float  PlaneDist,
			float  HitT,
			out float3 HitDX,
			out float3 HitDY )
		{
			float denom = dot( RayDir, PlaneN );
			float invD2 = 1.0f / max( denom * denom, 1e-5f );
			HitDX = RayDX * HitT - RayDir * ( PlaneDist * dot( RayDX, PlaneN ) * invD2 );
			HitDY = RayDY * HitT - RayDir * ( PlaneDist * dot( RayDY, PlaneN ) * invD2 );
		}

		float3 MaliangAtomWaveHeightDeriv( float2 p, float T, float Amp, float Freq )
		{
			float u = saturate( 0.5f - p.y * 0.5f );
			float u2 = u * u;
			float q = p.x * ( 7.5f * Freq ) - T * 1.85f;
			float r = p.x * ( 13.0f * Freq ) + p.y * ( 2.2f * Freq ) - T * 2.65f;
			float sq, cq, sr, cr;
			sincos( q, sq, cq );
			sincos( r, sr, cr );
			float z = u2 * Amp * ( 0.72f * sq + 0.28f * sr );
			float dzdx = u2 * Amp * ( 0.72f * ( 7.5f * Freq ) * cq + 0.28f * ( 13.0f * Freq ) * cr );
			float dzdy = -u * Amp * ( 0.72f * sq + 0.28f * sr ) + u2 * Amp * ( 0.28f * ( 2.2f * Freq ) * cr );
			return float3( z, dzdx, dzdy );
		}

		bool MaliangAtomRayWaveNewton(
			float3 RayO,
			float3 RayD,
			float  T,
			float  Amp,
			float  Freq,
			out float3 HitPos,
			out float3 HitNormal )
		{
			HitPos = vec3( 0.0f );
			HitNormal = float3( 0.0f, 0.0f, 1.0f );
			bool ok = false;
			if ( abs( RayD.z ) > 1e-4f )
			{
				float t = -RayO.z / RayD.z;
				for ( int it = 0; it < 4; ++it )
				{
					float3 pt = RayO + RayD * t;
					float3 wd = MaliangAtomWaveHeightDeriv( pt.xy, T, Amp, Freq );
					float df = RayD.z - wd.y * RayD.x - wd.z * RayD.y;
					if ( abs( df ) > 1e-4f )
					{
						t -= ( pt.z - wd.x ) / df;
					}
				}
				float3 h = RayO + RayD * t;
				float3 wf = MaliangAtomWaveHeightDeriv( h.xy, T, Amp, Freq );
				if ( t > 0.001f && abs( h.x ) <= 0.92f && abs( h.y ) <= 0.92f && abs( h.z - wf.x ) < 0.02f )
				{
					HitPos = h;
					HitNormal = MaliangSafeNormalize( float3( -wf.y, -wf.z, 1.0f ), float3( 0.0f, 0.0f, 1.0f ) );
					ok = true;
				}
			}
			return ok;
		}
	]]
}
