Code
[[
	float2 MaliangAtomQuadBezierSDF( float2 P, float2 A, float2 B, float2 C )
	{
		float2 a = B - A;
		float2 b = A - 2.0f * B + C;
		float2 c = a * 2.0f;
		float2 d = A - P;
		float bb = dot( b, b );
		float2 outRes = float2( 0.0f, 0.0f );
		if ( bb < 1e-6f )
		{
			float t0 = saturate( -dot( d, a ) / max( 2.0f * dot( a, a ), 1e-6f ) );
			outRes = float2( length( d + c * t0 ), t0 );
		}
		else
		{
			float kk = 1.0f / bb;
			float kx = kk * dot( a, b );
			float ky = kk * ( 2.0f * dot( a, a ) + dot( d, b ) ) * 0.33333334f;
			float kz = kk * dot( d, a );
			float p = ky - kx * kx;
			float q = kx * ( 2.0f * kx * kx - 3.0f * ky ) + kz;
			float h = q * q + 4.0f * p * p * p;
			if ( h >= 0.0f )
			{
				float sh = sqrt( h );
				float2 x = ( float2( sh, -sh ) - vec2( q ) ) * 0.5f;
				float2 uv = sign( x ) * pow( max( abs( x ), vec2( 1e-12f ) ), vec2( 0.33333334f ) );
				float t = saturate( uv.x + uv.y - kx );
				float2 qv = d + ( c + b * t ) * t;
				outRes = float2( sqrt( dot( qv, qv ) ), t );
			}
			else
			{
				float z = sqrt( max( -p, 1e-12f ) );
				float v = acos( clamp( q / min( p * z * 2.0f, -1e-12f ), -1.0f, 1.0f ) ) * 0.33333334f;
				float sv, cv;
				sincos( v, sv, cv );
				float n = sv * 1.73205081f;
				float3 t3 = saturate( float3( cv + cv, -n - cv, n - cv ) * z - vec3( kx ) );
				float2 q0 = d + ( c + b * t3.x ) * t3.x;
				float2 q1 = d + ( c + b * t3.y ) * t3.y;
				float2 q2 = d + ( c + b * t3.z ) * t3.z;
				float d0 = dot( q0, q0 );
				float d1 = dot( q1, q1 );
				float d2 = dot( q2, q2 );
				float2 r = ( d1 < d0 ) ? float2( d1, t3.y ) : float2( d0, t3.x );
				r = ( d2 < r.x ) ? float2( d2, t3.z ) : r;
				outRes = float2( sqrt( r.x ), r.y );
			}
		}
		return outRes;
	}

	float MaliangAtomHopfVillarceau(
		float3 P, float TorusLatRad, float FiberCount, float TubeRadius, float Spin4D,
		out float FiberPhase, out float FiberId )
	{
		float r2 = dot( P, P );
		float k = 2.0f / ( 1.0f + r2 );
		float4 q = float4( P * k, 1.0f - k );
		float s4, c4;
		sincos( Spin4D, s4, c4 );
		q.zw = float2( q.z * c4 - q.w * s4, q.z * s4 + q.w * c4 );
		float3 h = float3(
			2.0f * ( q.x * q.z + q.y * q.w ),
			2.0f * ( q.y * q.z - q.x * q.w ),
			dot( q.xy, q.xy ) - dot( q.zw, q.zw )
		);
		float N = max( floor( FiberCount + 0.5f ), 1.0f );
		float psi = MaliangSafeAtan2( h.y, h.x );
		float idx = floor( psi * ( N * 0.15915494f ) + 0.5f );
		float psiK = idx * ( 6.28318531f / N );
		float sT, cT, sP, cP;
		sincos( clamp( TorusLatRad, 0.15f, 2.99f ), sT, cT );
		sincos( psiK, sP, cP );
		float3 hStar = float3( sT * cP, sT * sP, cT );
		float dS3 = 0.5f * acos( clamp( dot( h, hStar ), -1.0f, 1.0f ) );
		FiberPhase = frac( MaliangSafeAtan2( q.y, q.x ) * 0.15915494f + 0.5f );
		FiberId = frac( idx / N ) * N;
		return 0.5f * ( 1.0f + r2 ) * dS3 - TubeRadius;
	}

	float MaliangAtomGyroidCarving(
		float3 P, float Scale, float WallThick, float Octave2Mix, out float3 GradN )
	{
		float s = max( Scale, 1e-3f );
		float3 q1 = P * s;
		float3 s1 = sin( q1 );
		float3 c1 = cos( q1 );
		float g = dot( s1, c1.yzx );
		float3 gr = c1 * c1.yzx - s1 * s1.zxy;
		if ( Octave2Mix > 0.01f )
		{
			float3 q2 = q1 * 2.03f + float3( 1.7f, 3.1f, 2.3f );
			float3 s2 = sin( q2 );
			float3 c2 = cos( q2 );
			g += dot( s2, c2.yzx ) * Octave2Mix;
			gr += ( c2 * c2.yzx - s2 * s2.zxy ) * ( 2.03f * Octave2Mix );
		}
		float gLen = max( sqrt( dot( gr, gr ) ), 0.35f );
		GradN = ( gr / gLen ) * ( ( g >= 0.0f ) ? 1.0f : -1.0f );
		return ( abs( g ) - WallThick ) / ( s * gLen );
	}

	float3 MaliangAtomJacobianCaustics(
		float2 P, float Time, float Depth, float WaveAmp, float DispSpread, float FoldSoftness )
	{
		float4 ph = float4(
			dot( P, float2(  1.31f,  0.79f ) ) + Time * 1.41f,
			dot( P, float2( -0.94f,  1.47f ) ) - Time * 1.19f,
			dot( P, float2(  1.83f, -1.24f ) ) + Time * 1.77f,
			dot( P, float2( -1.56f, -1.62f ) ) - Time * 1.53f );
		float4 s = -sin( ph ) * ( float4( 0.24f, 0.21f, 0.15f, 0.12f ) * WaveAmp );
		float Hxx = dot( s, float4( 1.7161f, 0.8836f, 3.3489f, 2.4336f ) );
		float Hyy = dot( s, float4( 0.6241f, 2.1609f, 1.5376f, 2.6244f ) );
		float Hxy = dot( s, float4( 1.0349f, -1.3818f, -2.2692f, 2.5272f ) );
		float trH = Hxx + Hyy;
		float detH = Hxx * Hyy - Hxy * Hxy;
		float3 alpha = max( Depth, 0.0f ) * float3( 0.2487f, 0.2504f, 0.2537f )
			* float3( 1.0f - DispSpread, 1.0f, 1.0f + DispSpread );
		float3 detJ = vec3( 1.0f ) + alpha * trH + ( alpha * alpha ) * detH;
		float eps = max( FoldSoftness, 0.08f );
		float3 focus = vec3( 1.0f ) / sqrt( detJ * detJ + vec3( eps * eps ) );
		return max( focus - vec3( 0.88f ), vec3( 0.0f ) );
	}

	float4 MaliangAtomHexForcefield(
		float2 UV, float Scale, float LineW, float Footprint,
		float HitDist, float HitAge, float WaveSpeed, float WaveWidth )
	{
		float2 p = UV * Scale;
		float2 r = float2( 1.0f, 1.7320508f );
		float2 h = r * 0.5f;
		float2 a = p - r * floor( p / r ) - h;
		float2 b = ( p - h ) - r * floor( ( p - h ) / r ) - h;
		float2 gv = ( dot( a, a ) < dot( b, b ) ) ? a : b;
		float2 id = p - gv;
		float2 q = abs( gv );
		float edgeDist = 0.5f - max( dot( q, float2( 0.5f, 0.8660254f ) ), q.x );
		float fw = max( Footprint * Scale, 0.006f );
		float border = 1.0f - smoothstep( LineW, LineW + fw, edgeDist );
		border = lerp( border, saturate( LineW * 4.0f ), smoothstep( 0.30f, 0.85f, fw ) );
		float cellHash = frac( sin( dot( id, float2( 127.1f, 311.7f ) ) ) * 43758.5453f );
		float age = max( HitAge, 0.0f );
		float dr = ( HitDist - age * WaveSpeed ) / max( WaveWidth, 0.02f );
		float ripple = exp( -( dr * dr ) ) * exp( -age * 2.2f );
		float cellFlash = smoothstep( 0.14f, 0.82f, ripple * ( 0.55f + 0.90f * cellHash ) );
		return float4( border, ripple, cellFlash, cellHash );
	}

	float MaliangAtomDashSDF( float Along, float TotalLen, float Period, float Duty, float WorldPerPx )
	{
		float wp = max( WorldPerPx, 1e-4f );
		float per = max( Period * pow( max( wp * 24.0f, 0.25f ), 0.30f ), 1e-3f );
		float centered = abs( Along - TotalLen * 0.5f );
		float ph = frac( centered / per + 0.5f ) - 0.5f;
		float signedD = ( abs( ph ) - saturate( Duty ) * 0.5f ) * per;
		float dash = 1.0f - smoothstep( -wp, wp, signedD );
		float endStem = 1.0f - smoothstep( per * 0.35f, per * 0.85f, min( Along, max( TotalLen - Along, 0.0f ) ) );
		return max( dash, endStem );
	}
]]

PixelShader =
{
	Code
	[[
		float4 MaliangAtomVoronoiCrackle(
			float2 UV, float Scale, float Jitter, float CrackWidth, float Footprint,
			out float2 EdgeNormal )
		{
			float2 p = UV * Scale;
			float2 n = floor( p );
			float2 f = frac( p );
			float2 mg = vec2( 0.0f );
			float2 mr = vec2( 0.0f );
			float md = 8.0f;
			float cellId = 0.0f;
			for ( int y = -1; y <= 1; ++y )
			{
				for ( int x = -1; x <= 1; ++x )
				{
					float2 g = float2( float( x ), float( y ) );
					float3 h = frac( float3( ( n + g ).xyx ) * float3( 0.1031f, 0.1030f, 0.0973f ) );
					h += dot( h, h.yzx + vec3( 33.33f ) );
					float2 r = g + frac( ( h.xx + h.yz ) * h.zy ) * saturate( Jitter ) - f;
					float d = dot( r, r );
					if ( d < md ) { md = d; mr = r; mg = g; cellId = frac( h.x + h.y ); }
				}
			}
			float edgeDist = 8.0f;
			EdgeNormal = float2( 0.0f, 1.0f );
			for ( int j = -1; j <= 1; ++j )
			{
				for ( int i = -1; i <= 1; ++i )
				{
					float2 g = mg + float2( float( i ), float( j ) );
					float3 h = frac( float3( ( n + g ).xyx ) * float3( 0.1031f, 0.1030f, 0.0973f ) );
					h += dot( h, h.yzx + vec3( 33.33f ) );
					float2 r = g + frac( ( h.xx + h.yz ) * h.zy ) * saturate( Jitter ) - f;
					float2 diff = r - mr;
					float d2 = dot( diff, diff );
					if ( d2 > 1e-5f )
					{
						float2 dir = diff / sqrt( d2 );
						float ed = dot( 0.5f * ( mr + r ), dir );
						if ( ed < edgeDist ) { edgeDist = ed; EdgeNormal = -dir; }
					}
				}
			}
			float aa = max( Footprint * Scale, 0.005f );
			float cw = max( CrackWidth, 0.004f );
			float crack = 1.0f - smoothstep( max( cw - aa, 0.0f ), cw + aa, edgeDist );
			return float4( edgeDist, sqrt( max( md, 0.0f ) ), cellId, crack );
		}

		float3 MaliangAtomTriplanarRNM(
			float3 WorldN, float3 NormTS_X, float3 NormTS_Y, float3 NormTS_Z, out float3 OutW )
		{
			float3 absN = abs( WorldN );
			float3 w = max( absN - vec3( 0.2f ), vec3( 1e-4f ) );
			w = w * w;
			w = w * w;
			OutW = w / ( w.x + w.y + w.z );
			float3 sgn = float3(
				( WorldN.x < 0.0f ) ? -1.0f : 1.0f,
				( WorldN.y < 0.0f ) ? -1.0f : 1.0f,
				( WorldN.z < 0.0f ) ? -1.0f : 1.0f );
			float3 tX = MaliangBlendNormalRNM( float3( WorldN.zy, absN.x ), NormTS_X );
			float3 tY = MaliangBlendNormalRNM( float3( WorldN.xz, absN.y ), NormTS_Y );
			float3 tZ = MaliangBlendNormalRNM( float3( WorldN.xy, absN.z ), NormTS_Z );
			tX.z *= sgn.x;
			tY.z *= sgn.y;
			tZ.z *= sgn.z;
			return MaliangSafeNormalize( tX.zyx * OutW.x + tY.xzy * OutW.y + tZ.xyz * OutW.z, WorldN );
		}

		float2 MaliangAtomPhasorNoise2D( float2 P, float2 Dir, float Freq, float Band )
		{
			float2 cell = floor( P );
			float2 fracP = P - cell;
			float2 w = Dir * ( 6.2831853f * Freq );
			float invVar = 3.14159265f * Band * Band;
			float2 Z = vec2( 0.0f );
			for ( int oy = -1; oy <= 1; ++oy )
			{
				for ( int ox = -1; ox <= 1; ++ox )
				{
					float2 nb = float2( float( ox ), float( oy ) );
					float2 id = cell + nb;
					float3 h = frac( sin( float3(
						dot( id, float2( 127.1f, 311.7f ) ),
						dot( id, float2( 269.5f, 183.3f ) ),
						dot( id, float2( 419.2f, 371.9f ) ) ) ) * 43758.5453f );
					float2 d = fracP - ( nb + h.xy );
					float env = exp( -invVar * dot( d, d ) );
					float s, c;
					sincos( dot( w, d ) + h.z * 6.2831853f, s, c );
					Z += env * float2( c, s );
				}
			}
			float phase = MaliangSafeAtan2( Z.y, Z.x );
			return float2( phase, length( Z ) );
		}

		void MaliangAtomRayPlaneDiff(
			float3 RayDir, float3 RayDX, float3 RayDY, float3 PlaneN, float PlaneDist, float HitT,
			out float3 HitDX, out float3 HitDY )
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
			float3 RayO, float3 RayD, float T, float Amp, float Freq,
			out float3 HitPos, out float3 HitNormal )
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
