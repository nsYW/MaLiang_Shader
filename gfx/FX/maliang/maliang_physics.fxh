Code
[[
	float MaliangAnalyticBounceY( float Y0, float Vy0, float Gravity, float FloorY, float Restitution, float t, out float HitFlash, out float FirstHitT )
	{
		HitFlash = 0.0f;
		float g = max( Gravity, 2.0f );
		float h0 = max( Y0 - FloorY, 0.5f );
		float e = clamp( Restitution, 0.15f, 0.92f );
		float vHit0 = sqrt( Vy0 * Vy0 + 2.0f * g * h0 );
		float t1 = ( Vy0 + vHit0 ) / g;
		FirstHitT = t1;
		if ( t < t1 )
		{
			return max( FloorY, Y0 + Vy0 * t - 0.5f * g * t * t );
		}
		float dt = t - t1;
		float vb1 = vHit0 * e;
		float d1 = 2.0f * vb1 / g;
		float oneMinusE = max( 1.0f - e, 0.05f );
		float tTot = d1 / oneMinusE;
		if ( dt >= tTot )
		{
			return FloorY;
		}
		float ratio = clamp( 1.0f - ( oneMinusE * dt ) / max( d1, 1e-4f ), 1e-5f, 1.0f );
		float n = floor( max( log( ratio ) / log( e ), 0.0f ) );
		float eN = MaliangSafePow( e, n );
		float tStart = d1 * ( 1.0f - eN ) / oneMinusE;
		float tau = max( dt - tStart, 0.0f );
		float vn = vb1 * eN;
		HitFlash = exp( -tau * 10.5f ) * MaliangSafePow( 0.80f, n );
		return FloorY + max( 0.0f, vn * tau - 0.5f * g * tau * tau );
	}

	float3 MaliangErraticDart( float T, float3 H )
	{
		float Str = saturate( ML_CFG_PHYS_ERRATIC );
		if ( Str < 0.01f )
		{
			return vec3( 0.0f );
		}
		float Rate = ( 0.68f + 0.52f * H.z ) * ML_CFG_GLOBAL_SPEED;
		float u = T * Rate + H.x * 13.0f;
		float seg0 = floor( u );
		float f = frac( u );
		float ease = smoothstep( 0.14f, 0.42f, f );
		float3 p0 = MaliangHash3( float3( seg0, H.x * 31.0f, H.y * 19.0f ), H.z, 1.0f ) - 0.5f;
		float3 p1 = MaliangHash3( float3( seg0 + 1.0f, H.x * 31.0f, H.y * 19.0f ), H.z, 1.0f ) - 0.5f;
		return lerp( p0, p1, ease ) * ( 18.0f * Str );
	}

	float3 MaliangApplyShieldDeflect( float3 LocalP, float IsHeadSpace, out float ShieldGraze )
	{
		ShieldGraze = 0.0f;
		float Str = saturate( ML_CFG_SHIELD_STRENGTH );
		if ( Str < 0.01f )
		{
			return LocalP;
		}
		float bs = max( ML_CFG_BODY_SCALE, 0.25f );
		float3 ShieldC = ( IsHeadSpace > 0.5f ) ? float3( 0.0f, -30.0f * bs, 2.0f * bs ) : float3( 0.0f, 126.0f * bs, 2.0f * bs );
		float R = max( ML_CFG_SHIELD_RADIUS * bs, 14.0f * bs );
		float3 D = LocalP - ShieldC;
		float3 Scaled = float3( D.x, D.y * 0.68f, D.z );
		float Dist = length( Scaled );
		if ( Dist < R + 10.0f )
		{
			float PushT = 1.0f - smoothstep( R * 0.55f, R + 10.0f, Dist );
			float3 OutDir = MaliangSafeNormalize( Scaled, float3( 0.0f, 1.0f, 0.0f ) );
			float TargetR = max( Dist, R );
			float3 Pushed = ShieldC + float3( OutDir.x * TargetR, ( OutDir.y * TargetR ) / 0.68f, OutDir.z * TargetR );
			ShieldGraze = ( 1.0f - smoothstep( R - 2.0f, R + 9.0f, Dist ) ) * Str;
			return lerp( LocalP, Pushed, PushT * Str );
		}
		return LocalP;
	}

	float3 MaliangPlexusTrajectoryEx( float3 AnchorPos, float T, float ModeId, out float HitFlash, out float LifeFade, out float FirstHitT, out float LocalTimeOut )
	{
		HitFlash = 0.0f;
		LifeFade = 1.0f;
		FirstHitT = 0.0f;
		LocalTimeOut = 0.0f;
		float3 HashKey = floor( AnchorPos + 0.5f );
		float3 H = MaliangHash3( HashKey, frac( dot( HashKey, float3( 0.013f, 0.017f, 0.023f ) ) ), ModeId );
		float Spd = ( 0.72f + 0.56f * H.y ) * ML_CFG_GLOBAL_SPEED;
		float Wt = T * Spd;
		float Gust = 0.65f + 0.35f * sin( T * 0.85f + H.x * 6.2831853f );

		if ( ModeId > 0.5f )
		{
			float CycleDur = 4.2f + 1.4f * H.z;
			float LocalT = frac( T * ( 0.24f * ML_CFG_GLOBAL_SPEED ) + H.x ) * CycleDur;
			LocalTimeOut = LocalT;
			float Life = LocalT / CycleDur;
			LifeFade = smoothstep( 0.0f, 0.08f, Life ) * ( 1.0f - smoothstep( 0.84f, 1.0f, Life ) );

			float bs = max( ML_CFG_BODY_SCALE, 0.25f );
			float3 P;
			float FloorY = 7.0f * bs;
			float StartY = clamp( AnchorPos.y + 42.0f * bs, 88.0f * bs, 198.0f * bs );
			float Vy0 = 8.0f + 16.0f * H.y + ML_CFG_PHYS_WIND_Y * 0.35f;
			if ( ML_CFG_PHYS_BOUNCE_ENABLE > 0.25f )
			{
				P.y = MaliangAnalyticBounceY( StartY, Vy0, ML_CFG_PHYS_GRAVITY, FloorY, ML_CFG_PHYS_RESTITUTION, LocalT, HitFlash, FirstHitT );
				HitFlash *= saturate( ML_CFG_PHYS_BOUNCE_ENABLE );
			}
			else
			{
				P.y = StartY + Vy0 * LocalT - 0.5f * ML_CFG_PHYS_GRAVITY * LocalT * LocalT;
				FirstHitT = 99.0f;
			}
			float3 CurlB = MaliangBeltramiCurl3D( AnchorPos * 0.48f + H * 14.0f, Wt * 0.65f ) * ( ML_CFG_PHYS_TURB_AMP * 0.42f * ML_CFG_GLOBAL_TURBULENCE );
			float PostHitT = max( LocalT - FirstHitT, 0.0f );
			float FricDecay = exp( -PostHitT * 1.15f );
			float EffDriftT = min( LocalT, FirstHitT ) + ( 1.0f - FricDecay ) / 1.15f;
			float WindDriftX = ML_CFG_PHYS_WIND_X * ( EffDriftT * 0.85f - 1.2f ) * Gust;
			float SpinB = MaliangWrapPhase( T, 0.06048f * ML_CFG_PHYS_ATTRACTOR * ML_CFG_GLOBAL_SPEED );
			float sB, cB;
			sincos( SpinB, sB, cB );
			float2 RotXZ = float2( AnchorPos.x * cB - AnchorPos.z * sB, AnchorPos.x * sB + AnchorPos.z * cB );
			P.x = RotXZ.x + WindDriftX + CurlB.x * ( 0.25f + 0.75f * FricDecay );
			P.z = RotXZ.y + CurlB.z * ( 0.25f + 0.75f * FricDecay );

			float ShieldG;
			P = MaliangApplyShieldDeflect( P, 0.0f, ShieldG );
			HitFlash = max( HitFlash, ShieldG * 0.65f );
			return P;
		}
		else
		{
			float bs = max( ML_CFG_BODY_SCALE, 0.25f );
			#ifdef MALIANG_HEAD_SPACE
				float3 Center = float3( 0.0f, -42.0f * bs, 18.0f * bs );
				float IsHeadSp = 1.0f;
			#else
				float3 Center = float3( 0.0f, 114.0f * bs, 18.0f * bs );
				float IsHeadSp = 0.0f;
			#endif
			float3 Rel = AnchorPos - Center;
			float OrbAng = T * ( 0.24f + 0.16f * H.z ) * ( 0.45f + ML_CFG_PHYS_ATTRACTOR ) * ML_CFG_GLOBAL_SPEED * ( ( H.x > 0.5f ) ? 1.0f : -1.0f );
			float sO, cO;
			sincos( OrbAng, sO, cO );
			float3 RotRel = MaliangRotY( Rel, cO, sO );

			float Breathe = 1.0f - saturate( ML_CFG_PHYS_ATTRACTOR ) * 0.24f * sin( Wt * 0.92f + H.x * 19.0f );
			RotRel *= Breathe;

			float3 CurlP = MaliangBeltramiCurl3D( AnchorPos * 0.44f + H * 21.0f, Wt * 0.76f ) * ( ML_CFG_PHYS_TURB_AMP * ML_CFG_GLOBAL_TURBULENCE );
			float3 Erratic = MaliangErraticDart( T * 0.65f, H ) * 0.45f;
			float3 Liss = float3(
				sin( Wt * 0.78f + H.x * 29.0f ) * 13.5f + ML_CFG_PHYS_WIND_X * 0.65f * sin( T * 0.48f + H.y * 9.0f ) * Gust,
				cos( Wt * 0.64f + H.y * 23.0f ) * 11.0f + ML_CFG_PHYS_WIND_Y * 0.45f * sin( T * 0.55f + H.z * 11.0f ),
				sin( Wt * 0.71f + H.z * 17.0f ) * 9.5f
			);
			float3 P = Center + RotRel + CurlP + Liss + Erratic;
			float ShieldG;
			P = MaliangApplyShieldDeflect( P, IsHeadSp, ShieldG );
			HitFlash = ShieldG * 0.45f;
			return P;
		}
	}

	float3 MaliangPlexusTrajectory( float3 AnchorPos, float T, float ModeId, out float HitFlash, out float LifeFade )
	{
		float DummyHitT, DummyLocT;
		return MaliangPlexusTrajectoryEx( AnchorPos, T, ModeId, HitFlash, LifeFade, DummyHitT, DummyLocT );
	}
]]
