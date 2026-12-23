PixelShader =
{
	Code
	[[
		void MaliangEvalRaySphere( float2 P, float2 dPdx, float2 dPdy, float3 BaseCol, float Flash, out float Alpha, out float3 OutRGB )
		{
			float R2 = dot( P, P );
			float SoftHalo = exp( -R2 * 2.15f ) * 0.46f * ( 1.0f - smoothstep( 0.30f, 0.98f, sqrt( R2 ) ) );
			float BodyR = 0.64f;
			float2 S = P / BodyR;
			float SR2 = dot( S, S );
			float pxFoot = clamp( ( length( dPdx ) + length( dPdy ) ) * ( 0.75f / BodyR ), 0.010f, 0.14f );
			if ( SR2 < 1.0f )
			{
				float sz = sqrt( 1.0f - SR2 );
				float3 N = float3( S.x, S.y, sz );
				float3 L1 = normalize( float3( -0.45f, 0.62f, 0.64f ) );
				float3 L2 = normalize( float3(  0.60f, -0.35f, 0.52f ) );
				float3 V = float3( 0.0f, 0.0f, 1.0f );
				float3 H1 = normalize( L1 + V );
				float NdotL = saturate( dot( N, L1 ) );
				float BackL = saturate( dot( N, L2 ) ) * 0.38f;
				float Spec = pow( saturate( dot( N, H1 ) ), 34.0f );
				float Fres = pow( saturate( 1.0f - sz ), 2.6f );
				float CoreGlow = exp( -SR2 * 3.8f ) * 0.45f;
				float EdgeAA = 1.0f - smoothstep( 1.0f - pxFoot, 1.0f, sqrt( SR2 ) );

				float3 Shade = BaseCol * ( 0.42f + 0.82f * NdotL + BackL + CoreGlow )
					+ lerp( BaseCol, float3( 1.00f, 0.98f, 0.92f ), 0.55f ) * ( Fres * 1.15f + Spec * 1.35f + Flash * 0.75f )
					+ MaliangPrismRimFast( sz, BaseCol, 0.34f );
				float3 HaloCol = BaseCol * ( 1.15f + 0.55f * Flash );
				float BodyA = EdgeAA * 0.96f;
				Alpha = saturate( BodyA + SoftHalo * ( 1.0f - BodyA * 0.65f ) );
				OutRGB = lerp( HaloCol, Shade, EdgeAA );
			}
			else
			{
				Alpha = saturate( SoftHalo );
				OutRGB = BaseCol * ( 1.15f + 0.55f * Flash );
			}
		}

		float4 MaliangTraceCubeSample(
			float3 ro,
			float3 rd,
			float3 invR,
			float3 BaseCol,
			float  Flash,
			float  SoftHalo,
			float  cx,
			float  sx,
			float  cy,
			float  sy,
			float  cz,
			float  sz,
			float  wireW,
			float  wireAA )
		{
			float3 bHalf = float3( 0.56f, 0.56f, 0.56f );
			float3 t0 = ( -bHalf - ro ) * invR;
			float3 t1 = (  bHalf - ro ) * invR;
			float3 tMinV = min( t0, t1 );
			float3 tMaxV = max( t0, t1 );
			float tNear = max( tMinV.x, max( tMinV.y, tMinV.z ) );
			float tFar  = min( tMaxV.x, min( tMaxV.y, tMaxV.z ) );

			float3 haloCol = BaseCol * ( 1.12f + 0.50f * Flash );
			float ha = saturate( SoftHalo );
			float4 outRes = float4( haloCol * ha, ha );

			if ( tNear < tFar && tFar > 0.0f )
			{
				float3 hit = ro + rd * tNear;
				float3 ah = abs( hit );
				float3 N = float3(
					( ah.x >= ah.y && ah.x >= ah.z ) ? sign( hit.x ) : 0.0f,
					( ah.y >  ah.x && ah.y >= ah.z ) ? sign( hit.y ) : 0.0f,
					( ah.z >  ah.x && ah.z >  ah.y ) ? sign( hit.z ) : 0.0f
				);
				float3 NW = MaliangRotX( MaliangRotY( MaliangRotZ( N, cz, -sz ), cy, -sy ), cx, -sx );
				float3 L1 = normalize( float3( -0.45f, 0.68f, 0.58f ) );
				float NdotL = saturate( dot( NW, L1 ) );
				float Fres = pow( saturate( 1.0f - abs( NW.z ) ), 2.2f );

				float3 dFace = bHalf - ah;
				float eXY = max( dFace.x, dFace.y );
				float eYZ = max( dFace.y, dFace.z );
				float eZX = max( dFace.z, dFace.x );
				float edgeDist = min( eXY, min( eYZ, eZX ) );
				float Wire = 1.0f - smoothstep( wireW, wireW + wireAA, edgeDist );
				float Depth = saturate( ( tFar - tNear ) * 0.72f );

				float3 FaceCol = BaseCol * ( 0.34f + 0.76f * NdotL + 0.25f * Depth );
				float3 EdgeCol = lerp( BaseCol, float3( 1.00f, 0.97f, 0.88f ), 0.58f ) * ( 1.45f + 0.65f * Flash );
				float3 rgb = lerp( FaceCol, EdgeCol, saturate( Wire * 0.88f + Fres * 0.35f ) ) + MaliangPrismRimFast( abs( NW.z ), BaseCol, 0.30f );
				float a = saturate( lerp( 0.72f, 0.98f, Wire ) + SoftHalo * 0.40f );
				outRes = float4( rgb * a, a );
			}
			return outRes;
		}

		void MaliangEvalRayCube( float2 P, float2 dPdx, float2 dPdy, float3 BaseCol, float3 Euler, float Flash, out float Alpha, out float3 OutRGB )
		{
			float R2 = dot( P, P );
			float SoftHalo = exp( -R2 * 2.20f ) * 0.38f * ( 1.0f - smoothstep( 0.32f, 0.98f, sqrt( R2 ) ) );
			float sx, cx, sy, cy, sz, cz;
			sincos( Euler.x, sx, cx );
			sincos( Euler.y, sy, cy );
			sincos( Euler.z, sz, cz );

			float3 roBase  = MaliangRotZ( MaliangRotY( MaliangRotX( float3( P * 1.48f, -2.6f ), cx, sx ), cy, sy ), cz, sz );
			float3 roAxisX = MaliangRotZ( MaliangRotY( MaliangRotX( float3( 1.48f, 0.0f, 0.0f ), cx, sx ), cy, sy ), cz, sz );
			float3 roAxisY = MaliangRotZ( MaliangRotY( MaliangRotX( float3( 0.0f, 1.48f, 0.0f ), cx, sx ), cy, sy ), cz, sz );
			float3 rd = MaliangRotZ( MaliangRotY( MaliangRotX( float3( 0.0f, 0.0f, 1.0f ), cx, sx ), cy, sy ), cz, sz );
			float3 invR = 1.0f / ( rd + float3( ( rd.x >= 0.0f ) ? 1e-5f : -1e-5f, ( rd.y >= 0.0f ) ? 1e-5f : -1e-5f, ( rd.z >= 0.0f ) ? 1e-5f : -1e-5f ) );

			float2 sDx = clamp( dPdx, float2( -0.22f, -0.22f ), float2( 0.22f, 0.22f ) );
			float2 sDy = clamp( dPdy, float2( -0.22f, -0.22f ), float2( 0.22f, 0.22f ) );
			float pxSpan = clamp( ( length( sDx ) + length( sDy ) ) * 0.55f, 0.005f, 0.065f );
			float wireW = max( 0.016f, pxSpan * 1.10f );
			float wireAA = max( 0.008f, pxSpan * 1.20f );

			float2 off0 = sDx * -0.375f + sDy * -0.125f;
			float2 off1 = sDx *  0.125f + sDy * -0.375f;
			float2 off2 = sDx * -0.125f + sDy *  0.375f;
			float2 off3 = sDx *  0.375f + sDy *  0.125f;

			float4 acc = MaliangTraceCubeSample( roBase + roAxisX * off0.x + roAxisY * off0.y, rd, invR, BaseCol, Flash, SoftHalo, cx, sx, cy, sy, cz, sz, wireW, wireAA )
				+ MaliangTraceCubeSample( roBase + roAxisX * off1.x + roAxisY * off1.y, rd, invR, BaseCol, Flash, SoftHalo, cx, sx, cy, sy, cz, sz, wireW, wireAA )
				+ MaliangTraceCubeSample( roBase + roAxisX * off2.x + roAxisY * off2.y, rd, invR, BaseCol, Flash, SoftHalo, cx, sx, cy, sy, cz, sz, wireW, wireAA )
				+ MaliangTraceCubeSample( roBase + roAxisX * off3.x + roAxisY * off3.y, rd, invR, BaseCol, Flash, SoftHalo, cx, sx, cy, sy, cz, sz, wireW, wireAA );

			Alpha = saturate( acc.a * 0.25f );
			OutRGB = acc.rgb / max( acc.a, 1e-4f );
		}

		void MaliangRenderPrimitive( int Mode, float2 P, float2 UV0, float3 BaseCol, float3 H, float T, float Flash, PdxTextureSampler2D DiffTex, out float Alpha, out float3 OutRGB )
		{
			float2 dPdx = ddx( P );
			float2 dPdy = ddy( P );

			if ( Mode == 1 )
			{
				MaliangEvalRaySphere( P, dPdx, dPdy, BaseCol, Flash, Alpha, OutRGB );
			}
			else if ( Mode == 2 )
			{
				float3 Euler = float3(
					H.x * 6.2831853f + T * ( 0.95f + 0.80f * H.y ) * ML_CFG_GLOBAL_SPIN,
					H.y * 6.2831853f + T * ( 0.75f + 0.90f * H.z ) * ML_CFG_GLOBAL_SPIN,
					H.z * 6.2831853f + T * ( 0.55f + 0.70f * H.x ) * ML_CFG_GLOBAL_SPIN
				);
				MaliangEvalRayCube( P, dPdx, dPdy, BaseCol, Euler, Flash, Alpha, OutRGB );
			}
			else if ( Mode == 3 )
			{
				float PR = length( P );
				float2 qC = abs( P );
				float dH = max( qC.x * 0.866025f + qC.y * 0.5f, qC.y ) - 0.54f;
				float fw = clamp( ( length( dPdx ) + length( dPdy ) ) * 0.65f, 0.005f, 0.055f );
				float CoreC = 1.0f - smoothstep( -fw, fw, dH );
				float Facet = ( 1.0f - smoothstep( 0.0f, max( 0.025f, fw * 1.8f ), abs( P.x * 0.866f - P.y * 0.5f ) ) ) * 0.55f;
				float GlowC = exp( -max( dH, 0.0f ) * 8.5f ) * 0.46f * ( 1.0f - smoothstep( 0.38f, 0.96f, PR ) );
				Alpha = saturate( CoreC * 0.94f + GlowC );
				OutRGB = lerp( BaseCol, float3( 1.00f, 0.97f, 0.90f ), saturate( Facet + Flash * 0.55f ) ) + MaliangPrismRimFast( saturate( 1.0f - PR * 0.72f ), BaseCol, 0.40f );
			}
			else if ( Mode == 5 )
			{
				float4 Tex = PdxTex2D( DiffTex, UV0 );
				Alpha = Tex.a;
				OutRGB = Tex.rgb * ( 1.18f + 0.55f * Flash );
			}
			else
			{
				float R2 = dot( P, P );
				float R = sqrt( R2 );
				float Core = exp( -R2 * 16.0f );
				float Halo = exp( -R2 * 2.65f ) * 0.62f;
				float ax = abs( P.x );
				float ay = abs( P.y );
				float Cross = ( exp( -ax * 15.0f - ay * 2.2f ) + exp( -ay * 15.0f - ax * 2.2f ) ) * 0.58f;
				float SoftE = 1.0f - smoothstep( 0.16f, 0.96f, R );
				Alpha = saturate( ( Core * 1.15f + Halo + Cross ) * SoftE );
				OutRGB = lerp( BaseCol, float3( 1.00f, 0.98f, 0.92f ), saturate( Core * 0.68f + Flash * 0.55f ) ) * ( 1.24f + 0.48f * Flash );
			}
		}
	]]
}
