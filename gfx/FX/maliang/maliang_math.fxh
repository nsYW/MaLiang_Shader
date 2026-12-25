Code
[[
	float MaliangAvgScale( float4x4 M )
	{
		float3 c0 = float3( GetMatrixData( M, 0, 0 ), GetMatrixData( M, 1, 0 ), GetMatrixData( M, 2, 0 ) );
		float3 c1 = float3( GetMatrixData( M, 0, 1 ), GetMatrixData( M, 1, 1 ), GetMatrixData( M, 2, 1 ) );
		float3 c2 = float3( GetMatrixData( M, 0, 2 ), GetMatrixData( M, 1, 2 ), GetMatrixData( M, 2, 2 ) );
		return ( length( c0 ) + length( c1 ) + length( c2 ) ) * 0.333333f;
	}

	float3 MaliangRotX( float3 V, float Ca, float Sa )
	{
		return float3( V.x, V.y * Ca - V.z * Sa, V.y * Sa + V.z * Ca );
	}

	float3 MaliangRotY( float3 V, float Ca, float Sa )
	{
		return float3( V.x * Ca - V.z * Sa, V.y, V.x * Sa + V.z * Ca );
	}

	float3 MaliangRotZ( float3 V, float Ca, float Sa )
	{
		return float3( V.x * Ca - V.y * Sa, V.x * Sa + V.y * Ca, V.z );
	}

	float3 MaliangHash3( float3 Key, float p1, float p2 )
	{
		uint3 v = uint3(
			uint( int( floor( Key.x * 64.0f + 0.5f ) ) + int( floor( p1 * 4096.0f + 0.5f ) ) * 73 ),
			uint( int( floor( Key.y * 64.0f + 0.5f ) ) + int( floor( p2 * 4096.0f + 0.5f ) ) * 151 ),
			uint( int( floor( Key.z * 64.0f + 0.5f ) ) + int( floor( ( p1 + p2 ) * 2048.0f + 0.5f ) ) * 283 )
		);
		v = v * 1664525u + 1013904223u;
		v.x += v.y * v.z;
		v.y += v.z * v.x;
		v.z += v.x * v.y;
		v ^= v >> 16u;
		v.x += v.y * v.z;
		v.y += v.z * v.x;
		v.z += v.x * v.y;
		return float3( v & 0x00FFFFFFu ) * ( 1.0f / 16777216.0f );
	}

	float MaliangSafePow( float x, float e )
	{
		return pow( max( x, 1e-5f ), e );
	}

	float3 MaliangSafePow3( float3 x, float e )
	{
		return pow( max( x, vec3( 1e-5f ) ), e );
	}

	float3 MaliangSafePow3v( float3 x, float3 e )
	{
		return pow( max( x, vec3( 1e-5f ) ), e );
	}

	float MaliangWrapPhase( float T, float Freq )
	{
		return frac( T * Freq ) * 6.2831853f;
	}

	float MaliangWrapScroll( float T, float Speed )
	{
		return frac( T * Speed );
	}

	float3 MaliangBeltramiCurl3D( float3 P, float T )
	{
		float3 q = P * 0.088f + float3( T * 0.55f, -T * 0.41f, T * 0.49f );
		float sx, cx, sy, cy, sz, cz;
		sincos( q.x, sx, cx );
		sincos( q.y, sy, cy );
		sincos( q.z, sz, cz );
		return float3( 0.75f * sz + 0.48f * cy, 0.58f * sx + 0.75f * cz, 0.48f * sy + 0.58f * cx );
	}

	float3 MaliangBeltramiCurl3DRot( float3 P, float T )
	{
		float3 Pr = float3(
			0.36f * P.x + 0.80f * P.y - 0.48f * P.z,
			-0.48f * P.x + 0.60f * P.y + 0.64f * P.z,
			0.80f * P.x + 0.60f * P.z
		);
		float3 c = MaliangBeltramiCurl3D( Pr, T );
		return float3(
			0.36f * c.x - 0.48f * c.y + 0.80f * c.z,
			0.80f * c.x + 0.60f * c.y,
			-0.48f * c.x + 0.64f * c.y + 0.60f * c.z
		);
	}

	float MaliangCapsuleSDF( float3 P, float3 A, float3 B, float R )
	{
		float3 pa = P - A;
		float3 ba = B - A;
		float h = saturate( dot( pa, ba ) / max( dot( ba, ba ), 1e-5f ) );
		return length( pa - ba * h ) - R;
	}

	float MaliangPortraitBodySDF( float3 LocalP, float IsHeadSpace )
	{
		float bs = max( ML_CFG_BODY_SCALE, 0.25f );
		float YOff = ( IsHeadSpace > 0.5f ) ? ( -156.0f * bs ) : 0.0f;
		float3 P = LocalP - float3( 0.0f, YOff, 0.0f );
		float dHead = length( P - float3( 0.0f, 156.0f * bs, -2.0f * bs ) ) - 11.5f * bs;
		float dTorso = MaliangCapsuleSDF( P, float3( 0.0f, 74.0f * bs, 0.0f ), float3( 0.0f, 136.0f * bs, 0.0f ), 14.5f * bs );
		float dLegs = MaliangCapsuleSDF( P, float3( 0.0f, 18.0f * bs, 2.0f * bs ), float3( 0.0f, 74.0f * bs, 0.0f ), 16.5f * bs );
		return min( min( dHead, dTorso ), dLegs );
	}

	float MaliangSoftBodyFade( float3 LocalP, float IsHeadSpace, float Softness )
	{
		float s = saturate( Softness );
		if ( s < 0.01f )
		{
			return 1.0f;
		}
		float bs = max( ML_CFG_BODY_SCALE, 0.25f );
		float d = MaliangPortraitBodySDF( LocalP, IsHeadSpace );
		return lerp( 1.0f, smoothstep( -3.5f * bs, ( 8.5f * s + 1.5f ) * bs, d ), s );
	}

	float MaliangHeadAvoidFade( float3 LocalP, float IsHeadSpace, float Softness )
	{
		float s = saturate( Softness );
		if ( s < 0.01f )
		{
			return 1.0f;
		}
		float bs = max( ML_CFG_BODY_SCALE, 0.25f );
		float3 HeadC = ( IsHeadSpace > 0.5f ) ? float3( 0.0f, 0.0f, -2.0f * bs ) : float3( 0.0f, 156.0f * bs, -2.0f * bs );
		float dHead = length( LocalP - HeadC ) - 11.5f * bs;
		return lerp( 1.0f, smoothstep( -1.5f * bs, ( 7.5f * s + 1.5f ) * bs, dHead ), s * 0.65f );
	}

	void MaliangDecodeQuad( float3 Pos, float3 Nrm, float2 UV1In, out float2 Corner, out float3 CenterPos, out float2 BaseUV1 )
	{
		Corner = Nrm.xy * 1.41421356f;
		CenterPos = Pos - float3( Corner.x * 0.08f, Corner.y * 0.08f, 0.0f );
		BaseUV1 = UV1In - Corner * 0.0004f;
	}

	float2 MaliangRecoverUV1( float2 UV1In, float2 UV0 )
	{
		#ifdef MALIANG_UV1_EMBED
			return UV1In - ( UV0 - float2( 0.5f, 0.5f ) ) * 0.02f;
		#else
			return UV1In;
		#endif
	}

	float3 MaliangSafeNormalize( float3 V, float3 Fallback )
	{
		float len2 = dot( V, V );
		return ( len2 > 1e-10f ) ? ( V * rsqrt( len2 ) ) : Fallback;
	}

	float3 MaliangVertexTangent( float3 Normal, float3 Tangent )
	{
		float3 Fallback = ( abs( Normal.y ) < 0.99f ) ? cross( float3( 0.0f, 1.0f, 0.0f ), Normal ) : float3( 1.0f, 0.0f, 0.0f );
		return MaliangSafeNormalize( Tangent, MaliangSafeNormalize( Fallback, float3( 1.0f, 0.0f, 0.0f ) ) );
	}

	float3 MaliangTransformNormalWorld( float4x4 W, float3 N )
	{
		float3 c0 = float3( GetMatrixData( W, 0, 0 ), GetMatrixData( W, 1, 0 ), GetMatrixData( W, 2, 0 ) );
		float3 c1 = float3( GetMatrixData( W, 0, 1 ), GetMatrixData( W, 1, 1 ), GetMatrixData( W, 2, 1 ) );
		float3 c2 = float3( GetMatrixData( W, 0, 2 ), GetMatrixData( W, 1, 2 ), GetMatrixData( W, 2, 2 ) );
		float3 cof0 = cross( c1, c2 );
		float3 cof1 = cross( c2, c0 );
		float3 cof2 = cross( c0, c1 );
		float detSign = ( dot( c0, cof0 ) < 0.0f ) ? -1.0f : 1.0f;
		return MaliangSafeNormalize( ( cof0 * N.x + cof1 * N.y + cof2 * N.z ) * detSign, float3( 0.0f, 1.0f, 0.0f ) );
	}

	float3 MaliangInverseWorldPos( float4x4 W, float3 WorldPos )
	{
		float3 c0 = float3( GetMatrixData( W, 0, 0 ), GetMatrixData( W, 1, 0 ), GetMatrixData( W, 2, 0 ) );
		float3 c1 = float3( GetMatrixData( W, 0, 1 ), GetMatrixData( W, 1, 1 ), GetMatrixData( W, 2, 1 ) );
		float3 c2 = float3( GetMatrixData( W, 0, 2 ), GetMatrixData( W, 1, 2 ), GetMatrixData( W, 2, 2 ) );
		float3 t  = float3( GetMatrixData( W, 0, 3 ), GetMatrixData( W, 1, 3 ), GetMatrixData( W, 2, 3 ) );
		float3 cof0 = cross( c1, c2 );
		float3 cof1 = cross( c2, c0 );
		float3 cof2 = cross( c0, c1 );
		float det = dot( c0, cof0 );
		float invDet = ( abs( det ) > 1e-8f ) ? ( 1.0f / det ) : 0.0f;
		float3 d = WorldPos - t;
		return float3( dot( cof0, d ), dot( cof1, d ), dot( cof2, d ) ) * invDet;
	}

	float3 MaliangInverseWorldDir( float4x4 W, float3 WorldDir )
	{
		float3 c0 = float3( GetMatrixData( W, 0, 0 ), GetMatrixData( W, 1, 0 ), GetMatrixData( W, 2, 0 ) );
		float3 c1 = float3( GetMatrixData( W, 0, 1 ), GetMatrixData( W, 1, 1 ), GetMatrixData( W, 2, 1 ) );
		float3 c2 = float3( GetMatrixData( W, 0, 2 ), GetMatrixData( W, 1, 2 ), GetMatrixData( W, 2, 2 ) );
		float3 cof0 = cross( c1, c2 );
		float3 cof1 = cross( c2, c0 );
		float3 cof2 = cross( c0, c1 );
		float det = dot( c0, cof0 );
		float invDet = ( abs( det ) > 1e-8f ) ? ( 1.0f / det ) : 0.0f;
		return float3( dot( cof0, WorldDir ), dot( cof1, WorldDir ), dot( cof2, WorldDir ) ) * invDet;
	}

	float MaliangSafeAtan2( float y, float x )
	{
		return atan2( y, ( abs( x ) + abs( y ) < 1e-6f ) ? 1e-6f : x );
	}

	void MaliangBillboardBasis( float3 WorldPos, out float3 Forward, out float3 Right, out float3 Up )
	{
		Forward = MaliangSafeNormalize( CameraPosition - WorldPos, MaliangSafeNormalize( -CameraLookAtDir, float3( 0.0f, 0.0f, -1.0f ) ) );
		float3 UpRef = MaliangSafeNormalize( CameraUpDir, float3( 0.0f, 1.0f, 0.0f ) );
		float3 RightFb = MaliangSafeNormalize( CameraRightDir, float3( 1.0f, 0.0f, 0.0f ) );
		float3 RawR = cross( UpRef, Forward );
		float poleW = smoothstep( 0.94f, 0.995f, abs( dot( UpRef, Forward ) ) );
		float3 SafeR = lerp( MaliangSafeNormalize( RawR, RightFb ), MaliangSafeNormalize( RightFb - Forward * dot( RightFb, Forward ), RightFb ), poleW );
		Right = MaliangSafeNormalize( SafeR, RightFb );
		Up = cross( Forward, Right );
	}

	float MaliangClampScreenSize( float WorldHalfSize, float3 WorldPos, float MinNdc, float MaxNdc )
	{
		float depth = max( dot( CameraLookAtDir, WorldPos - CameraPosition ), max( ZNear, 0.1f ) );
		return clamp( WorldHalfSize, depth * MinNdc, depth * MaxNdc );
	}

	float MaliangFaceFrustumAvoid( float3 ParticleWorld, float3 HeadWorld, float HeadRad, float Strength )
	{
		float s = saturate( Strength );
		if ( s < 0.01f )
		{
			return 1.0f;
		}
		float3 seg = HeadWorld - CameraPosition;
		float segLen2 = max( dot( seg, seg ), 1e-4f );
		float t = dot( ParticleWorld - CameraPosition, seg ) / segLen2;
		float inFront = smoothstep( 0.08f, 0.22f, t ) * ( 1.0f - smoothstep( 0.94f, 1.08f, t ) );
		if ( inFront <= 0.005f )
		{
			return 1.0f;
		}
		float3 closest = CameraPosition + seg * saturate( t );
		float dist = length( ParticleWorld - closest );
		float coneR = max( HeadRad, 1.0f ) * lerp( 0.55f, 1.0f, saturate( t ) );
		float occ = ( 1.0f - smoothstep( coneR * 0.65f, coneR * 1.45f, dist ) ) * inFront;
		return 1.0f - s * occ;
	}

	void MaliangHandFrame( float4x4 WorldMatrix, out float3 HoverOrigin, out float3 CamRight, out float3 WorldUp, out float3 CamFwd, out float AvgScale )
	{
		AvgScale = MaliangAvgScale( WorldMatrix );
		float3x3 W3 = CastTo3x3( WorldMatrix );
		float3 TipDir = MaliangSafeNormalize( mul( W3, float3( -1.0f, 0.0f, 0.0f ) ), float3( 0.0f, -1.0f, 0.0f ) );
		float DownFactor = saturate( -TipDir.y );
		#ifdef MALIANG_FINGERTIP
			float3 AnchorLocal = float3( -2.50f, 0.20f, 0.0f );
			float TipExtend = 0.70f;
			float HoverFwd = 0.95f;
			float DownDrop = 1.95f;
		#else
			float3 AnchorLocal = float3( -2.50f, 0.20f, 0.0f );
			float TipExtend = 0.90f;
			float HoverFwd = 1.15f;
			float DownDrop = 2.55f;
		#endif
		float3 HandWorld = mul( WorldMatrix, float4( AnchorLocal, 1.0f ) ).xyz;
		float3 CamToHand = CameraPosition - HandWorld;
		CamFwd = MaliangSafeNormalize( float3( CamToHand.x, 0.0f, CamToHand.z ), float3( 0.0f, 0.0f, -1.0f ) );
		WorldUp = float3( 0.0f, 1.0f, 0.0f );
		CamRight = MaliangSafeNormalize( cross( WorldUp, CamFwd ), float3( 1.0f, 0.0f, 0.0f ) );
		HoverOrigin = HandWorld + TipDir * ( TipExtend * AvgScale ) + CamFwd * ( HoverFwd * AvgScale ) - WorldUp * ( DownDrop * DownFactor * AvgScale );
	}

	float3 MaliangToneGuard( float3 RGB, float Knee, float Ceiling, float DesatK )
	{
		float3 c = clamp( RGB, vec3( 0.0f ), vec3( 65504.0f ) );
		float peak = max( c.r, max( c.g, c.b ) );
		if ( peak <= Knee )
		{
			return c;
		}
		float d = max( Ceiling - Knee, 0.05f );
		float ex = peak - Knee;
		float newPeak = Knee + ( d * ex ) / ( d + ex );
		c *= newPeak / max( peak, 1e-5f );
		if ( DesatK > 0.0f )
		{
			float g = 1.0f - 1.0f / ( 1.0f + DesatK * ( peak - newPeak ) );
			c = lerp( c, vec3( newPeak ), g );
		}
		return c;
	}

	float3 MaliangPrismRimFast( float NdotV, float3 BaseRGB, float Strength )
	{
		float3 x = saturate( vec3( 1.0f ) - NdotV * float3( 0.92f, 1.00f, 1.10f ) );
		float3 x2 = x * x;
		float3 SpecSplit = float3( x2.r * x.r, x2.g * sqrt( x.g ), x2.b );
		float Lum = max( dot( BaseRGB, float3( 0.2126f, 0.7152f, 0.0722f ) ), 0.18f );
		return SpecSplit * lerp( BaseRGB, vec3( Lum ), 0.35f ) * ( x2.g * Strength );
	}

	float MaliangBoxSDF( float2 P, float2 B )
	{
		float2 q = abs( P ) - B;
		return length( max( q, vec2( 0.0f ) ) ) + min( max( q.x, q.y ), 0.0f );
	}

	float MaliangSegSDF( float2 P, float2 A, float2 B )
	{
		float2 pa = P - A;
		float2 ba = B - A;
		float h = saturate( dot( pa, ba ) / max( dot( ba, ba ), 1e-5f ) );
		return length( pa - ba * h );
	}

	float3 MaliangColorOverLife( float Life, float3 C0, float3 C1, float3 C2 )
	{
		float u = saturate( Life );
		float3 Mid = lerp( C0, C1, smoothstep( 0.0f, 0.48f, u ) );
		return lerp( Mid, C2, smoothstep( 0.45f, 1.0f, u ) );
	}

	float MaliangCubicBezier1D( float t, float P1, float P2 )
	{
		float u = saturate( t );
		float iu = 1.0f - u;
		float iu2 = iu * iu;
		float u2 = u * u;
		return 3.0f * iu2 * u * P1 + 3.0f * iu * u2 * P2 + u2 * u;
	}

	float3 MaliangCubicBezier3D( float t, float3 P0, float3 P1, float3 P2, float3 P3 )
	{
		float u = saturate( t );
		float iu = 1.0f - u;
		float iu2 = iu * iu;
		float u2 = u * u;
		return P0 * ( iu2 * iu ) + P1 * ( 3.0f * iu2 * u ) + P2 * ( 3.0f * iu * u2 ) + P3 * ( u2 * u );
	}

	float3 MaliangCubicBezier3DTangent( float t, float3 P0, float3 P1, float3 P2, float3 P3 )
	{
		float u = saturate( t );
		float iu = 1.0f - u;
		return ( P1 - P0 ) * ( 3.0f * iu * iu ) + ( P2 - P1 ) * ( 6.0f * iu * u ) + ( P3 - P2 ) * ( 3.0f * u * u );
	}

	float MaliangStaggerEase( float T, float CycleRate, float IdNorm, float DelayStep, float P1, float P2 )
	{
		float Ph = frac( T * CycleRate - IdNorm * DelayStep );
		float Up = MaliangCubicBezier1D( saturate( Ph * 2.35f ), P1, P2 );
		float Dn = MaliangCubicBezier1D( saturate( ( Ph - 0.56f ) * 2.28f ), P1, P2 );
		return saturate( Up * ( 1.0f - Dn ) );
	}

	float3 MaliangTwistDeform( float3 P, float CenterY, float TwistRate, float Phase )
	{
		float Ang = ( P.y - CenterY ) * TwistRate + Phase;
		float Sa, Ca;
		sincos( Ang, Sa, Ca );
		return MaliangRotY( P, Ca, Sa );
	}

	float3 MaliangTwistNormal( float3 N, float y, float CenterY, float TwistRate, float Phase )
	{
		float Ang = ( y - CenterY ) * TwistRate + Phase;
		float Sa, Ca;
		sincos( Ang, Sa, Ca );
		return MaliangRotY( N, Ca, Sa );
	}

	float3 MaliangTwistNormalExact( float3 P, float3 N, float CenterY, float TwistRate, float Phase )
	{
		float Ang = ( P.y - CenterY ) * TwistRate + Phase;
		float Sa, Ca;
		sincos( Ang, Sa, Ca );
		float3 Ns = float3( N.x, N.y + TwistRate * ( P.z * N.x - P.x * N.z ), N.z );
		return MaliangSafeNormalize( MaliangRotY( Ns, Ca, Sa ), N );
	}

	float3 MaliangTwistTangentExact( float3 P, float3 T, float CenterY, float TwistRate, float Phase )
	{
		float Ang = ( P.y - CenterY ) * TwistRate + Phase;
		float Sa, Ca;
		sincos( Ang, Sa, Ca );
		float3 Ts = float3( T.x - P.z * TwistRate * T.y, T.y, T.z + P.x * TwistRate * T.y );
		return MaliangSafeNormalize( MaliangRotY( Ts, Ca, Sa ), T );
	}

	float3 MaliangBlendNormalRNM( float3 BaseN, float3 DetailN )
	{
		float3 t = BaseN + float3( 0.0f, 0.0f, 1.0f );
		float3 u = float3( -DetailN.x, -DetailN.y, DetailN.z );
		return MaliangSafeNormalize( t * dot( t, u ) - u * max( t.z, 1e-4f ), BaseN );
	}

	float MaliangIGN( float2 PixelPos )
	{
		return frac( 52.9829189f * frac( dot( PixelPos, float2( 0.06711056f, 0.00583715f ) ) ) );
	}

	float2 MaliangUnpackQuant8x2( float Packed )
	{
		float q = floor( saturate( Packed ) * 65535.0f + 0.5f );
		float hi = floor( q * 0.00390625f );
		float lo = q - hi * 256.0f;
		return float2( hi * 0.00392157f, lo * 0.00392157f );
	}

	float MaliangSmoothMin( float a, float b, float k )
	{
		float kk = max( k, 1e-4f );
		float h = saturate( 0.5f + 0.5f * ( b - a ) / kk );
		return lerp( b, a, h ) - kk * h * ( 1.0f - h );
	}

	float MaliangEaseOutBack( float t, float Overshoot )
	{
		float x = saturate( t );
		float c3 = Overshoot + 1.0f;
		float xm = x - 1.0f;
		return 1.0f + c3 * ( xm * xm * xm ) + Overshoot * ( xm * xm );
	}

	float MaliangSpringOsc( float t, float Freq, float Decay )
	{
		float x = max( t, 0.0f );
		return 1.0f - exp( -x * Decay ) * cos( x * Freq );
	}
]]

PixelShader =
{
	Code
	[[
		float2 MaliangSampleCurlCloud( PdxTextureSampler2D NoiseLUT, float2 uv1, float2 uv2, float warpAmp )
		{
			float4 s1 = PdxTex2D( NoiseLUT, uv1 );
			float2 curl = ( s1.ba - 0.5f ) * warpAmp;
			float4 s2 = PdxTex2D( NoiseLUT, uv2 + curl );
			return float2( s1.r * 0.56f + s2.r * 0.44f, s1.g * 0.46f + s2.g * 0.54f );
		}

		float2 MaliangSampleCurlCloudLod0( PdxTextureSampler2D NoiseLUT, float2 uv1, float2 uv2, float warpAmp )
		{
			float4 s1 = PdxTex2DLod0( NoiseLUT, uv1 );
			float2 curl = ( s1.ba - 0.5f ) * warpAmp;
			float4 s2 = PdxTex2DLod0( NoiseLUT, uv2 + curl );
			return float2( s1.r * 0.56f + s2.r * 0.44f, s1.g * 0.46f + s2.g * 0.54f );
		}

		float2 MaliangSampleVolume3DLod0( PdxTextureSampler2D NoiseLUT, float3 P, float warpAmp )
		{
			float z0 = floor( P.z );
			float zf = P.z - z0;
			float w = zf * zf * ( 3.0f - 2.0f * zf );
			float2 off0 = float2( z0 * 0.381966f, z0 * 0.618034f );
			float2 off1 = off0 + float2( 0.381966f, 0.618034f );
			float4 a = PdxTex2DLod0( NoiseLUT, P.xy + off0 );
			float2 adv = ( a.ba - 0.5f ) * warpAmp;
			float4 b = PdxTex2DLod0( NoiseLUT, P.xy + off1 + adv );
			return lerp( a.rg, b.rg, w );
		}

		float2 MaliangSampleVolume3D( PdxTextureSampler2D NoiseLUT, float3 P, float warpAmp )
		{
			float z0 = floor( P.z );
			float zf = P.z - z0;
			float w = zf * zf * ( 3.0f - 2.0f * zf );
			float2 off0 = float2( z0 * 0.381966f, z0 * 0.618034f );
			float2 off1 = off0 + float2( 0.381966f, 0.618034f );
			float4 a = PdxTex2D( NoiseLUT, P.xy + off0 );
			float2 adv = ( a.ba - 0.5f ) * warpAmp;
			float4 b = PdxTex2D( NoiseLUT, P.xy + off1 + adv );
			return lerp( a.rg, b.rg, w );
		}

		float MaliangSharpenA2C( float Alpha, float2 UV, PdxTextureSampler2D Sampler, float Cutoff )
		{
			float2 TexSize;
			PdxTex2DSize( Sampler, TexSize );
			float2 sUV = UV * TexSize;
			float2 dx = ddx_fine( sUV );
			float2 dy = ddy_fine( sUV );
			float mip = max( 0.0f, 0.5f * log2( max( max( dot( dx, dx ), dot( dy, dy ) ), 1e-6f ) ) );
			float rescaled = Alpha * ( 1.0f + mip * 0.25f );
			float fw = abs( ddx_fine( rescaled ) ) + abs( ddy_fine( rescaled ) );
			return saturate( ( ( rescaled - Cutoff ) / max( fw, 0.0001f ) ) + 0.5f );
		}
	]]
}
