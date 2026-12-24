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

	void MaliangAtomDeformBarr(
		inout float3 P, inout float3 N, inout float3 T,
		float CenterY, float TaperRate, float TwistRate, float BendCurv, float2 BendBounds )
	{
		float dy = P.y - CenterY;
		float fRaw = 1.0f + TaperRate * dy;
		float f = max( fRaw, 0.05f );
		float df = ( fRaw > 0.05f ) ? TaperRate : 0.0f;
		T = float3( f * T.x + P.x * df * T.y, T.y, f * T.z + P.z * df * T.y );
		N = float3( N.x, f * N.y - df * ( P.x * N.x + P.z * N.z ), N.z );
		P.xz *= f;

		float sw, cw;
		sincos( dy * TwistRate, sw, cw );
		float3 twT = float3( T.x - P.z * TwistRate * T.y, T.y, T.z + P.x * TwistRate * T.y );
		float3 twN = float3( N.x, N.y + TwistRate * ( P.z * N.x - P.x * N.z ), N.z );
		P = float3( P.x * cw - P.z * sw, P.y, P.x * sw + P.z * cw );
		T = float3( twT.x * cw - twT.z * sw, twT.y, twT.x * sw + twT.z * cw );
		N = float3( twN.x * cw - twN.z * sw, twN.y, twN.x * sw + twN.z * cw );

		float s = clamp( dy, BendBounds.x, BendBounds.y );
		float rem = dy - s;
		float th = BendCurv * s;
		float sb, cb;
		sincos( th, sb, cb );
		float spX = s * ( ( abs( th ) > 0.02f ) ? ( ( 1.0f - cb ) / th ) : ( 0.5f * th * ( 1.0f - th * th * 0.0833333f ) ) );
		float spY = CenterY + s * ( ( abs( th ) > 0.02f ) ? ( sb / th ) : ( 1.0f - th * th * 0.1666667f ) );
		float sig = ( abs( rem ) < 1e-5f ) ? max( 1.0f - BendCurv * P.x, 0.05f ) : 1.0f;
		P = float3( spX + P.x * cb + rem * sb, spY - P.x * sb + rem * cb, P.z );
		T = float3( T.x * cb + ( sig * T.y ) * sb, -T.x * sb + ( sig * T.y ) * cb, T.z );
		N = MaliangSafeNormalize( float3( ( sig * N.x ) * cb + N.y * sb, -( sig * N.x ) * sb + N.y * cb, sig * N.z ), float3( 0.0f, 1.0f, 0.0f ) );
		T = MaliangSafeNormalize( T - N * dot( T, N ), float3( 1.0f, 0.0f, 0.0f ) );
	}

	void MaliangAtomConePageCurl(
		float4 CurlParams, float CurlAngle,
		inout float3 Pos, inout float3 Nrm, inout float3 Tan )
	{
		float sP, cP;
		sincos( CurlAngle, sP, cP );
		float2 q = float2( Pos.x * cP + Pos.y * sP, -Pos.x * sP + Pos.y * cP );
		float x1 = q.x - CurlParams.x;
		if ( x1 > 0.0f )
		{
			float dyRaw = q.y - CurlParams.y;
			float dy = sqrt( dyRaw * dyRaw + 0.25f );
			float apexBlend = smoothstep( -1.5f, 1.5f, dyRaw );
			float R = sqrt( x1 * x1 + dy * dy );
			float sA = x1 / R;
			float cA = dy / R;
			float sT, cT, sB, cB, sR, cR;
			sincos( clamp( CurlParams.z, 0.08f, 1.56f ), sT, cT );
			float r = R * sT;
			sincos( MaliangSafeAtan2( x1, dy ) / max( sT, 0.08f ), sB, cB );
			float omc = 1.0f - cB;
			float3 eR = float3( sT * sB, cT * cT + sT * sT * cB, sT * cT * omc );
			float3 eA = float3( cB, -sB * sT, sB * cT );
			float3 nC = float3( -sB * cT, sT * cT * omc, sT * sT + cT * cT * cB );
			sincos( CurlParams.w, sR, cR );
			float3 pC = MaliangRotY( float3( r * sB, R + CurlParams.y - r * omc * sT, r * omc * cT ) + nC * Pos.z, cR, sR );
			float2 nQ = float2( Nrm.x * cP + Nrm.y * sP, -Nrm.x * sP + Nrm.y * cP );
			float2 tQ = float2( Tan.x * cP + Tan.y * sP, -Tan.x * sP + Tan.y * cP );
			float3 nC1 = MaliangRotY( eR * ( nQ.x * sA + nQ.y * cA ) + eA * ( nQ.x * cA - nQ.y * sA ) + nC * Nrm.z, cR, sR );
			float3 tC1 = MaliangRotY( eR * ( tQ.x * sA + tQ.y * cA ) + eA * ( tQ.x * cA - tQ.y * sA ) + nC * Tan.z, cR, sR );
			float px = pC.x + CurlParams.x;
			float3 curledPos = float3( px * cP - pC.y * sP, px * sP + pC.y * cP, pC.z );
			float3 curledNrm = MaliangSafeNormalize( float3( nC1.x * cP - nC1.y * sP, nC1.x * sP + nC1.y * cP, nC1.z ), Nrm );
			float3 curledTan = MaliangSafeNormalize( float3( tC1.x * cP - tC1.y * sP, tC1.x * sP + tC1.y * cP, tC1.z ), Tan );
			Pos = lerp( Pos, curledPos, apexBlend );
			Nrm = MaliangSafeNormalize( lerp( Nrm, curledNrm, apexBlend ), Nrm );
			Tan = MaliangSafeNormalize( lerp( Tan, curledTan, apexBlend ), Tan );
		}
	}

	void MaliangAtomPGAScrewMotor(
		float3 Pivot, float3 AxisDir, float AngleRad, float AxialSlide,
		inout float3 Pos, inout float3 Normal, inout float3 Tangent )
	{
		float3 u = MaliangSafeNormalize( AxisDir, float3( 0.0f, 1.0f, 0.0f ) );
		float3 m = cross( Pivot, u );
		float s, c;
		sincos( AngleRad * 0.5f, s, c );
		float4 r  = float4( u * s, c );
		float4 qd = float4( m * s + u * ( 0.5f * AxialSlide * c ), -0.5f * AxialSlide * s );
		float3 trans = 2.0f * ( r.w * qd.xyz - qd.w * r.xyz + cross( r.xyz, qd.xyz ) );
		float3 tp = 2.0f * cross( r.xyz, Pos );
		Pos     = Pos + r.w * tp + cross( r.xyz, tp ) + trans;
		float3 tn = 2.0f * cross( r.xyz, Normal );
		Normal  = Normal + r.w * tn + cross( r.xyz, tn );
		float3 tt = 2.0f * cross( r.xyz, Tangent );
		Tangent = Tangent + r.w * tt + cross( r.xyz, tt );
	}

	float2 MaliangAtomConformalDroste(
		float2 P, float2 FocusA, float R1, float R2,
		float Strands, float TwistTurns, float ZoomPhase,
		out float ConformalScale )
	{
		float aLen = length( FocusA );
		float2 a = ( aLen > 0.92f ) ? ( FocusA * ( 0.92f / aLen ) ) : FocusA;
		float2 num = P - a;
		float2 den = float2( 1.0f - ( a.x * P.x + a.y * P.y ), a.y * P.x - a.x * P.y );
		float den2 = max( dot( den, den ), 1e-6f );
		float2 z = float2( dot( num, den ), num.y * den.x - num.x * den.y ) / den2;

		float r2 = max( dot( z, z ), 1e-8f );
		float2 w = float2( 0.5f * log( r2 ), MaliangSafeAtan2( z.y, z.x ) );

		float lnRatio = max( log( max( R2 / max( R1, 1e-4f ), 1.05f ) ), 0.05f );
		float k = max( floor( Strands + 0.5f ), 1.0f );
		float b = floor( TwistTurns + 0.5f ) * lnRatio * 0.15915494f;
		float2 wp = float2( k * w.x + b * w.y, k * w.y - b * w.x );

		float uTile = frac( wp.x / lnRatio + ZoomPhase ) * lnRatio;
		float rOut = R1 * exp( uTile );
		float sO, cO;
		sincos( wp.y, sO, cO );
		ConformalScale = ( rOut / sqrt( r2 ) ) * sqrt( k * k + b * b ) * ( ( 1.0f - dot( a, a ) ) / den2 );
		return float2( cO, sO ) * rOut;
	}

	void MaliangAtomFlowMapDualPhase(
		float2 UV, float2 FlowRG, float PhaseNoise, float Time,
		float FlowSpeed, float CycleRate, float2 FlowJump,
		out float2 UV0, out float2 UV1, out float BlendW )
	{
		float2 flow = ( FlowRG * 2.0f - vec2( 1.0f ) ) * FlowSpeed;
		float t = Time * CycleRate + PhaseNoise;
		float p0 = frac( t );
		float p1 = frac( t + 0.5f );
		UV0 = UV - flow * ( p0 - 0.5f ) + floor( t ) * FlowJump;
		UV1 = UV - flow * ( p1 - 0.5f ) + floor( t + 0.5f ) * FlowJump;
		BlendW = abs( 2.0f * p0 - 1.0f );
	}

	void MaliangAtomHoloGlitchPrism(
		float2 UV, float T, float GlitchAmt, float PrismAmt, float ScanFreq,
		out float2 uvR, out float2 uvG, out float2 uvB, out float ScanMask )
	{
		float g = saturate( GlitchAmt );
		float tStep = floor( T * 12.0f );
		float3 hT = MaliangHash3( float3( tStep, 1.3f, 7.1f ), 0.2f, 0.5f );
		float burst = smoothstep( 1.0f - g * 0.65f, 1.001f, hT.x );
		float3 hRow  = MaliangHash3( float3( floor( UV.y * 18.0f ), tStep, 2.7f ), 0.1f, 0.4f );
		float3 hFine = MaliangHash3( float3( floor( UV.y * 64.0f ), tStep, 9.3f ), 0.3f, 0.8f );
		float shear = ( ( hRow.x - 0.5f ) * step( 0.68f, hRow.y ) * 0.14f + ( hFine.x - 0.5f ) * step( 0.84f, hFine.y ) * 0.04f ) * burst * g;
		float2 rad = UV - float2( 0.5f, 0.5f );
		float2 disp = rad * ( PrismAmt * ( 0.03f + 0.16f * dot( rad, rad ) ) ) + float2( shear * 0.45f, 0.0f );
		uvG = UV + float2( shear, 0.0f );
		uvR = uvG + disp;
		uvB = uvG - disp;
		float scan = 0.5f + 0.5f * sin( UV.y * ScanFreq * 6.2831853f - T * 4.5f );
		float rb = frac( UV.y - T * 0.35f ) - 0.5f;
		ScanMask = lerp( 1.0f, ( 0.72f + 0.28f * scan ) * ( 0.88f + 0.28f * exp( -( rb * rb ) * 28.0f ) ), g );
	}
]]

PixelShader =
{
	Code
	[[
		float MaliangAtomSeamGridAA( float2 UV, float2 dUVdx, float2 dUVdy, float2 Scale, float LineW )
		{
			float2 p = UV * Scale;
			float2 fp = ( abs( dUVdx ) + abs( dUVdy ) ) * Scale;
			float cx = MaliangAtomBoxFilterPulse( p.x, LineW, fp.x );
			float cy = MaliangAtomBoxFilterPulse( p.y, LineW, fp.y );
			return 1.0f - ( 1.0f - cx ) * ( 1.0f - cy );
		}

		float2 MaliangAtomNearestUVAA( float2 UV, float2 dUVdx, float2 dUVdy, float2 TexRes, float Sharpness )
		{
			float2 tileUV = UV * TexRes;
			float2 dxdy = max( max( abs( dUVdx * TexRes ), abs( dUVdy * TexRes ) ), vec2( 1e-4f ) );
			float2 delta = frac( tileUV ) - vec2( 0.5f );
			float2 aa = saturate( ( vec2( 0.5f ) - abs( delta ) ) * Sharpness / dxdy );
			return UV - ( delta * aa ) / max( TexRes, vec2( 1.0f ) );
		}

		void MaliangAtomEyeCorneaRefract(
			float2 BaseUV, float3 N, float3 T, float3 B, float3 V,
			float IrisRadius, float DepthScale, float CorneaIOR,
			out float2 RefractedUV, out float LimbusMask, out float3 IrisCausticN )
		{
			float3 V_ts = float3( dot( V, T ), dot( V, B ), max( dot( V, N ), 0.05f ) );
			float eta = 1.0f / max( CorneaIOR, 1.01f );
			float k = max( 1.0f - eta * eta * ( 1.0f - V_ts.z * V_ts.z ), 0.04f );
			float3 R_ts = float3( -V_ts.xy * eta, -sqrt( k ) );
			float2 c = ( BaseUV - float2( 0.5f, 0.5f ) ) / max( IrisRadius, 0.05f );
			float r2 = dot( c, c );
			float domeH = saturate( 1.0f - r2 );
			RefractedUV = BaseUV + ( R_ts.xy / max( -R_ts.z, 0.25f ) ) * ( domeH * DepthScale );
			LimbusMask = smoothstep( 0.76f, 0.96f, r2 ) * ( 1.0f - smoothstep( 0.96f, 1.12f, r2 ) );
			float3 bowl = N - ( T * c.x + B * c.y ) * ( 0.45f * domeH );
			IrisCausticN = MaliangSafeNormalize( bowl, N );
		}

		void MaliangAtomInteriorMap(
			float2 UV, float3 V_ts, float2 GridScale, float RoomDepth,
			out float2 WallUV, out float2 RoomId, out float3 WallNormalTS, out float FaceId )
		{
			float2 p = UV * GridScale;
			RoomId = floor( p );
			float2 f = frac( p );
			float3 ro = float3( f * 2.0f - vec2( 1.0f ), 0.0f );
			float3 rd = -V_ts;
			float3 rdS = float3(
				( abs( rd.x ) < 1e-5f ) ? ( ( rd.x >= 0.0f ) ? 1e-5f : -1e-5f ) : rd.x,
				( abs( rd.y ) < 1e-5f ) ? ( ( rd.y >= 0.0f ) ? 1e-5f : -1e-5f ) : rd.y,
				min( rd.z, -1e-4f ) );
			float D = max( RoomDepth, 0.10f );
			float sx = ( rdS.x >= 0.0f ) ? 1.0f : -1.0f;
			float sy = ( rdS.y >= 0.0f ) ? 1.0f : -1.0f;
			float3 t = ( float3( sx, sy, -D ) - ro ) / rdS;
			float tHit = min( t.x, min( t.y, t.z ) );
			float3 hit = ro + rdS * tHit;
			float invD = 1.0f / D;
			if ( t.z <= t.x && t.z <= t.y )
			{
				WallUV = hit.xy * 0.5f + vec2( 0.5f );
				WallNormalTS = float3( 0.0f, 0.0f, 1.0f );
				FaceId = 0.0f;
			}
			else if ( t.x < t.y )
			{
				WallUV = float2( saturate( -hit.z * invD ), hit.y * 0.5f + 0.5f );
				WallNormalTS = float3( -sx, 0.0f, 0.0f );
				FaceId = 1.0f;
			}
			else
			{
				WallUV = float2( hit.x * 0.5f + 0.5f, saturate( -hit.z * invD ) );
				WallNormalTS = float3( 0.0f, -sy, 0.0f );
				FaceId = ( sy < 0.0f ) ? 2.0f : 3.0f;
			}
		}

		float2 MaliangAtomPoincareHyperbolic(
			float2 DiskUV, float P, float Q,
			out float EdgeDistAA, out float FoldDepth, out float Parity )
		{
			float2 zOut = DiskUV;
			EdgeDistAA = 1.0f;
			FoldDepth = 0.0f;
			Parity = 1.0f;
			if ( dot( DiskUV, DiskUV ) < 0.998f )
			{
				float sp, cp, sq, cq;
				sincos( 3.14159265f / max( P, 3.0f ), sp, cp );
				sincos( 3.14159265f / max( Q, 3.0f ), sq, cq );
				float denom = sqrt( max( cq * cq - sp * sp, 1e-5f ) );
				float dC = cq / denom;
				float rC = sp / denom;
				float rC2 = rC * rC;
				float2 n2 = float2( -sp, cp );
				float2 z = DiskUV;
				float scale = 1.0f;
				float depth = 0.0f;
				float par = 1.0f;
				for ( int i = 0; i < 12; ++i )
				{
					if ( z.y < 0.0f ) { z.y = -z.y; par = -par; depth += 1.0f; }
					float d2 = dot( z, n2 );
					if ( d2 > 0.0f ) { z -= 2.0f * d2 * n2; par = -par; depth += 1.0f; }
					float2 v = z - float2( dC, 0.0f );
					float v2 = dot( v, v );
					if ( v2 < rC2 )
					{
						float k = rC2 / max( v2, 1e-6f );
						z = float2( dC, 0.0f ) + v * k;
						scale *= k;
						par = -par;
						depth += 1.0f;
					}
				}
				float dArc = abs( length( z - float2( dC, 0.0f ) ) - rC );
				float dLine1 = abs( z.y );
				float dLine2 = abs( dot( z, n2 ) );
				EdgeDistAA = min( min( dLine1, dLine2 ), dArc ) / max( scale, 1e-4f );
				FoldDepth = depth;
				Parity = par;
				zOut = z;
			}
			return zOut;
		}

		float4 MaliangAtomCurlDomainWarp(
			PdxTextureSampler2D NoiseLUT, float2 UV, float Time,
			float2 FlowVel, float Warp1, float Warp2, float DetailFreq )
		{
			float4 s0 = PdxTex2D( NoiseLUT, UV + FlowVel * Time );
			float2 q = ( s0.ba - vec2( 0.5f ) ) * 2.0f;
			float2 uv1 = UV * DetailFreq + q * Warp1 + float2( 0.37f, 0.71f ) - FlowVel * ( Time * 0.65f );
			float4 s1 = PdxTex2D( NoiseLUT, uv1 );
			float2 r = ( s1.ba - vec2( 0.5f ) ) * 2.0f;
			float2 uv2 = UV * ( DetailFreq * 1.45f ) + r * Warp2 + q * ( Warp1 * 0.35f );
			float4 s2 = PdxTex2D( NoiseLUT, uv2 );
			float2 c2 = ( s2.ba - vec2( 0.5f ) ) * 2.0f;
			float2 grad = float2( -c2.y, c2.x ) * 0.65f + float2( -q.y, q.x ) * 0.35f;
			return float4( s2.r * 0.62f + s1.r * 0.38f, s2.g * 0.58f + s1.g * 0.42f, grad.x, grad.y );
		}
	]]
}
