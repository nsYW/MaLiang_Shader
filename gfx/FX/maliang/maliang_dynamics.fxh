VertexShader =
{
	Code
	[[
		float3 MaliangRodriguesRMF( float3 T0, float3 T1, float3 u )
		{
			float c = dot( T0, T1 );
			float3 v = cross( T0, T1 );
			float k = 1.0f / max( 1.0f + c, 1e-4f );
			float3 vu = cross( v, u );
			return u + vu + cross( v, vu ) * k;
		}

		float3 MaliangInwardRectify( float3 Delta, float3 N, float MaxInward, float Band, out float SlopeOut )
		{
			float dPerp = dot( Delta, N );
			float pen = -( dPerp + MaxInward );
			float t = saturate( ( pen + Band ) / ( 2.0f * Band ) );
			float corr = ( pen > Band ) ? pen : ( t * t * Band );
			SlopeOut = ( pen > Band ) ? 0.0f : ( 1.0f - t );
			return Delta + N * corr;
		}

		void MaliangApplyClothWaveTBN(
			float s,
			float uLat,
			float PhaseSeed,
			float InstPhase,
			float T,
			float Ls,
			float Lu,
			float A1,
			float A2,
			float A3,
			float k1,
			float w1,
			float3 T0,
			float3 B0,
			float3 N0,
			float HandSign,
			inout float3 Pos,
			inout float3 Nrm,
			inout float3 Tan )
		{
			float E = s * s * ( 1.5f - 0.5f * s );
			float dEds = 1.5f * s * ( 2.0f - s );
			float Gust = 1.0f + 0.28f * sin( T * 0.72f + InstPhase ) + 0.14f * sin( T * 1.165f + InstPhase * 2.3f );
			float p0 = PhaseSeed * 6.2831853f + InstPhase;
			float th1 = k1 * s - w1 * T + p0;
			float th2 = ( 2.15f * k1 ) * s - ( 2.35f * w1 ) * T + p0 * 1.7f + 2.4f * uLat;
			float s1, c1, s2, c2;
			sincos( th1, s1, c1 );
			sincos( th2, s2, c2 );

			float c1p = c1 * 0.8253356f - s1 * 0.5646425f;
			float s1p = s1 * 0.8253356f + c1 * 0.5646425f;
			float dN = Gust * E * ( A1 * s1 + A2 * s2 );
			float dB = Gust * E * ( A3 * c1p );
			float dT = -0.5f * ( dN * dN + dB * dB ) / max( Ls, 2.0f );

			float3 Delta = N0 * dN + B0 * dB + T0 * dT;
			float rectSlope;
			Delta = MaliangInwardRectify( Delta, N0, 0.25f, 0.50f, rectSlope );
			Pos += Delta;

			float ddNds = Gust * ( dEds * ( A1 * s1 + A2 * s2 ) + E * ( A1 * k1 * c1 + A2 * ( 2.15f * k1 ) * c2 ) ) * rectSlope;
			float ddNdu = Gust * E * ( A2 * 2.4f * c2 ) * rectSlope;
			float ddBds = Gust * ( dEds * A3 * c1p - E * ( A3 * k1 * s1p ) );

			float3 Tn = MaliangSafeNormalize( T0 + ( N0 * ddNds + B0 * ddBds ) / max( Ls, 2.0f ), T0 );
			float3 Bn = MaliangSafeNormalize( B0 + N0 * ( ddNdu / max( Lu, 2.0f ) ), B0 );
			float3 Nn = MaliangSafeNormalize( cross( Tn, Bn ) * HandSign, N0 );
			if ( dot( Nn, N0 ) < 0.0f ) { Nn = -Nn; }
			Tan = MaliangSafeNormalize( Tn - Nn * dot( Tn, Nn ), T0 );
			Nrm = Nn;
		}

		void MaliangApplyMicroMotion(
			float2 UV1In,
			float2 UV0,
			float4x4 WorldMatrix,
			float HandSign,
			inout float3 Pos,
			inout float3 Nrm,
			inout float3 Tan )
		{
			#ifdef MALIANG_VAT_DEFORM
				float Tv = MaliangTime() * ML_CFG_GLOBAL_SPEED * ML_CFG_VAT_FPS;
				float3 WPosV = float3( GetMatrixData( WorldMatrix, 0, 3 ), GetMatrixData( WorldMatrix, 1, 3 ), GetMatrixData( WorldMatrix, 2, 3 ) );
				float InstPhV = frac( dot( WPosV, float3( 0.137f, 0.293f, 0.419f ) ) );
				float2 VatDim;
				PdxTex2DSize( DiffuseMap, VatDim );
				float vatW = max( VatDim.x, 1.0f );
				float vatH = max( VatDim.y, 2.0f );
				float uSnap = ( clamp( floor( saturate( UV1In.x ) * vatW ), 0.0f, vatW - 1.0f ) + 0.5f ) / vatW;
				#ifdef MALIANG_VAT_DUAL_ROW
					float nFrames = max( floor( vatH * 0.5f ), 1.0f );
					float fCont = frac( Tv / nFrames + InstPhV ) * nFrames;
					float f0 = floor( fCont );
					float f1 = ( f0 + 1.0f >= nFrames ) ? 0.0f : ( f0 + 1.0f );
					float ff = fCont - f0;
					float vDisp0 = ( f0 * 2.0f + 0.5f ) / vatH;
					float vDisp1 = ( f1 * 2.0f + 0.5f ) / vatH;
					float vNrm0  = ( f0 * 2.0f + 1.5f ) / vatH;
					float vNrm1  = ( f1 * 2.0f + 1.5f ) / vatH;
					float4 d0 = PdxTex2DLod0( DiffuseMap, float2( uSnap, vDisp0 ) );
					float4 d1 = PdxTex2DLod0( DiffuseMap, float2( uSnap, vDisp1 ) );
					float4 n0 = PdxTex2DLod0( DiffuseMap, float2( uSnap, vNrm0 ) );
					float4 n1 = PdxTex2DLod0( DiffuseMap, float2( uSnap, vNrm1 ) );
					float3 VatDisp = lerp( d0.xyz, d1.xyz, ff ) * ML_CFG_VAT_AMP;
					Pos += VatDisp;
					Nrm = MaliangSafeNormalize( lerp( n0.xyz, n1.xyz, ff ), Nrm );
					Tan = MaliangSafeNormalize( Tan - Nrm * dot( Tan, Nrm ), Tan );
				#else
					float fCont = frac( Tv / vatH + InstPhV ) * vatH;
					float f0 = floor( fCont );
					float f1 = ( f0 + 1.0f >= vatH ) ? 0.0f : ( f0 + 1.0f );
					float ff = fCont - f0;
					float4 s0 = PdxTex2DLod0( DiffuseMap, float2( uSnap, ( f0 + 0.5f ) / vatH ) );
					float4 s1 = PdxTex2DLod0( DiffuseMap, float2( uSnap, ( f1 + 0.5f ) / vatH ) );
					float4 VatSample = lerp( s0, s1, ff );
					#ifdef MALIANG_VAT_HDR
						float3 VatDisp = VatSample.xyz * ML_CFG_VAT_AMP;
					#else
						float3 VatDisp = ( VatSample.xyz * 2.0f - vec3( 1.0f ) ) * ML_CFG_VAT_AMP;
					#endif
					Pos += VatDisp;
					float3 VatN = MaliangSafeNormalize( Nrm + VatDisp * 0.025f, Nrm );
					Nrm = VatN;
					Tan = MaliangSafeNormalize( Tan - Nrm * dot( Tan, Nrm ), Tan );
				#endif
			#endif
			#ifdef MALIANG_CLOTH_DYN
				float bs = max( ML_CFG_BODY_SCALE, 0.25f );
				float T = MaliangTime() * ML_CFG_GLOBAL_SPEED;
				float3 WPos = float3( GetMatrixData( WorldMatrix, 0, 3 ), GetMatrixData( WorldMatrix, 1, 3 ), GetMatrixData( WorldMatrix, 2, 3 ) );
				float InstPhase = frac( dot( WPos, float3( 0.137f, 0.293f, 0.419f ) ) ) * 6.2831853f;
				float ModeId = floor( UV1In.x + 0.0001f );
				float ArcS = saturate( ( UV1In.x - ModeId ) / 0.98f );
				float PhaseSeed = saturate( UV1In.y );

				if ( ModeId < 0.5f )
				{
					float ChestM = smoothstep( 98.0f * bs, 122.0f * bs, Pos.y ) * ( 1.0f - smoothstep( 128.0f * bs, 144.0f * bs, Pos.y ) ) * saturate( -Pos.z * ( 0.055f / bs ) );
					Pos += Nrm * ( 0.22f * ML_CFG_DYN_WIND_AMP * ChestM * sin( T * 1.256637f + InstPhase ) );
					#ifdef MALIANG_MYTHIC_SCALE
						if ( Pos.y < 86.0f * bs )
						{
							float TailMask = 1.0f - smoothstep( 38.0f * bs, 86.0f * bs, Pos.y );
							float HorizR = length( Pos.xz );
							float TailArc = ( 86.0f * bs - Pos.y ) * ( 0.042f / bs ) + HorizR * ( 0.032f / bs );
							float TipGain = saturate( TailMask * ( 0.48f + 0.72f * smoothstep( 12.0f * bs, 95.0f * bs, HorizR ) ) );
							float SwPh1 = TailArc * 1.45f - T * 2.15f + InstPhase;
							float SwPh2 = TailArc * 2.75f - T * 3.45f + InstPhase * 1.6f;
							float sS1, cS1, sS2, cS2;
							sincos( SwPh1, sS1, cS1 );
							sincos( SwPh2, sS2, cS2 );
							float Amp = ML_CFG_DYN_WIND_AMP * TipGain * bs;
							float dX = ( 5.2f * sS1 + 1.6f * sS2 ) * Amp;
							float dZ = ( 4.4f * cS1 + 1.3f * cS2 ) * Amp;
							float FloorClear = smoothstep( 0.5f * bs, 18.0f * bs, Pos.y );
							float dY = ( 1.4f * sS1 * FloorClear + 0.85f * ( 0.5f + 0.5f * cS1 ) * ( 1.0f - FloorClear ) ) * Amp;
							Pos += float3( dX, dY, dZ );
							Pos.y = max( Pos.y, 0.15f * bs );
							float YawTilt = ( 0.14f * cS1 + 0.05f * cS2 ) * ML_CFG_DYN_WIND_AMP * TipGain;
							float sYt, cYt;
							sincos( YawTilt, sYt, cYt );
							Nrm = MaliangSafeNormalize( MaliangRotY( Nrm, cYt, sYt ), Nrm );
							Tan = MaliangSafeNormalize( MaliangRotY( Tan, cYt, sYt ), Tan );
						}
					#endif
				}
				else if ( ModeId < 3.5f )
				{
					float Ls = ( ( ModeId < 1.5f ) ? 44.0f : ( ( ModeId < 2.5f ) ? 72.0f : 78.0f ) ) * bs;
					float A1 = ( ( ModeId < 1.5f ) ? 1.55f : ( ( ModeId < 2.5f ) ? 2.10f : 3.20f ) ) * ML_CFG_DYN_WIND_AMP * bs;
					float A2 = A1 * 0.36f;
					float A3 = A1 * 0.42f;
					float k1 = ( ModeId < 1.5f ) ? 3.8f : ( ( ModeId < 2.5f ) ? 3.2f : 4.6f );
					float w1 = ( ModeId < 1.5f ) ? 1.9f : ( ( ModeId < 2.5f ) ? 1.55f : 2.25f );
					float3 gLocC = MaliangSafeNormalize( MaliangInverseWorldDir( WorldMatrix, float3( 0.0f, -1.0f, 0.0f ) ), float3( 0.0f, -1.0f, 0.0f ) );
					float3 gProj = gLocC - Nrm * dot( gLocC, Nrm );
					float3 DropT = ( dot( gProj, gProj ) > 0.04f ) ? MaliangSafeNormalize( gProj, Tan ) : Tan;
					float3 LatB = MaliangSafeNormalize( cross( Nrm, DropT ) * HandSign, float3( 0.0f, 0.0f, 1.0f ) );
					float3 OutTan = DropT;
					MaliangApplyClothWaveTBN( ArcS, UV0.x * 2.0f - 1.0f, PhaseSeed, InstPhase, T, Ls, 28.0f * bs, A1, A2, A3, k1, w1, DropT, LatB, Nrm, HandSign, Pos, Nrm, OutTan );
					Tan = MaliangSafeNormalize( Tan - Nrm * dot( Tan, Nrm ), OutTan );
				}
				else if ( ModeId < 4.5f )
				{
					float phiK = PhaseSeed * 6.2831853f + InstPhase;
					float thX = ( 0.085f * sin( T * 2.15f + phiK ) + 0.032f * sin( T * 3.72f + phiK * 2.1f ) ) * ML_CFG_DYN_BEAD_SWAY;
					float thZ = ( 0.068f * cos( T * 1.87f + phiK * 1.4f ) ) * ML_CFG_DYN_BEAD_SWAY;
					float Lstr = 14.0f * bs;
					Pos += float3( thX, 0.5f * ( thX * thX + thZ * thZ ), thZ ) * ( Lstr * ArcS );
				}
				else
				{
					float3 gLoc = MaliangSafeNormalize( MaliangInverseWorldDir( WorldMatrix, float3( 0.0f, -1.0f, 0.0f ) ), float3( 0.0f, -1.0f, 0.0f ) );
					float3 RestDown = float3( 0.0f, -1.0f, 0.0f );
					float3 AimDir = MaliangSafeNormalize( lerp( RestDown, gLoc, ArcS ), RestDown );
					float phiK = PhaseSeed * 6.2831853f + InstPhase;
					float sway = 0.095f * ML_CFG_DYN_BEAD_SWAY * sin( T * 2.45f + phiK ) * ArcS;
					float3 Swung = MaliangSafeNormalize( AimDir + float3( sway, 0.0f, sway * 0.65f ), RestDown );
					float3 Pivot = Pos - RestDown * ( 12.0f * bs * ArcS );
					Pos = Pivot + MaliangRodriguesRMF( RestDown, Swung, Pos - Pivot );
					Nrm = MaliangSafeNormalize( MaliangRodriguesRMF( RestDown, Swung, Nrm ), Nrm );
					Tan = MaliangSafeNormalize( MaliangRodriguesRMF( RestDown, Swung, Tan ), Tan );
				}
			#endif
			#ifdef MALIANG_SCROLL_UNROLL
				float Ts = MaliangTime() * ML_CFG_GLOBAL_SPEED;
				float ScrollCycle = 0.5f - 0.5f * cos( Ts * 0.72f );
				float OpenFrac = saturate( lerp( 0.12f, 1.0f, MaliangEaseOutBack( ScrollCycle, 0.32f ) * saturate( ML_CFG_SCROLL_PROGRESS ) ) );
				float ExcessU = saturate( UV0.x ) - OpenFrac;
				if ( ExcessU > 0.0f )
				{
					float bsS = max( ML_CFG_BODY_SCALE, 0.25f );
					float ArcLen = ExcessU * 44.0f * bsS;
					float r0 = 3.2f * bsS;
					float aPitch = 0.18f * bsS;
					float RollAng = ( sqrt( r0 * r0 + 2.0f * aPitch * ArcLen ) - r0 ) / max( aPitch, 1e-4f );
					float RollR = r0 + aPitch * RollAng;
					float CreaseX = Pos.x - ArcLen;
					float CreaseZ = Pos.z + r0;
					float sRo, cRo;
					sincos( RollAng, sRo, cRo );
					Pos.x = CreaseX + RollR * sRo;
					Pos.z = CreaseZ - RollR * cRo;
					Nrm = MaliangSafeNormalize( MaliangRotY( Nrm, cRo, -sRo ), Nrm );
					Tan = MaliangSafeNormalize( MaliangRotY( Tan, cRo, -sRo ), Tan );
				}
			#endif
			#ifdef MALIANG_SHATTER_FX
				float Tsh = MaliangTime() * ML_CFG_GLOBAL_SPEED;
				float2 ShardCell = floor( UV0 * 8.0f );
				float2 CellFrac = frac( UV0 * 8.0f ) - 0.5f;
				float3 ShH = MaliangHash3( float3( UV1In.x * 16.0f, ShardCell.x, ShardCell.y ), UV1In.x, 0.42f );
				float ShCycle = frac( Tsh * 0.24f + ShH.x * 0.08f );
				#ifdef MALIANG_SHATTER_REVERSE
					float ShAmt = saturate( 1.0f - MaliangEaseOutBack( saturate( ShCycle * 1.45f ), 0.65f ) );
				#else
					float ShEnv = smoothstep( 0.0f, 0.18f, ShCycle ) * ( 1.0f - smoothstep( 0.80f, 1.0f, ShCycle ) );
					float ShAmt = saturate( MaliangSpringOsc( ShCycle * 2.6f, 8.5f, 3.2f ) * ShEnv );
				#endif
				ShAmt *= saturate( ML_CFG_SHATTER_PROGRESS );
				if ( ShAmt > 0.002f )
				{
					float3 BitSh = MaliangSafeNormalize( cross( Nrm, Tan ) * HandSign, float3( 0.0f, 0.0f, 1.0f ) );
					float3 ShardOff = ( Tan * CellFrac.x + BitSh * CellFrac.y ) * 3.5f;
					float3 PivotSh = Pos - ShardOff;
					float3 ExplDir = MaliangSafeNormalize( Nrm + ( ShH - 0.5f ) * 1.45f, float3( 0.0f, 1.0f, 0.0f ) );
					float3 SpinAxis = MaliangSafeNormalize( ShH - 0.5f, float3( 0.0f, 1.0f, 0.0f ) );
					float HalfAng = ShAmt * ( 2.4f + ShH.y * 3.2f );
					float sHa, cHa;
					sincos( HalfAng, sHa, cHa );
					float4 ShQ = float4( SpinAxis * sHa, cHa );
					Pos = PivotSh + MaliangQuatRotate( ShQ, ShardOff ) + ExplDir * ( 26.0f * ShAmt ) + float3( 0.0f, -12.0f * ShAmt * ShAmt, 0.0f );
					Nrm = MaliangSafeNormalize( MaliangQuatRotate( ShQ, Nrm ), Nrm );
					Tan = MaliangSafeNormalize( MaliangQuatRotate( ShQ, Tan ), Tan );
				}
			#endif
			#ifdef MALIANG_DEFORM_BARR
				float bsB = max( ML_CFG_BODY_SCALE, 0.25f );
				float Tb = MaliangTime() * ML_CFG_GLOBAL_SPEED;
				float BendCurv = sin( Tb * 1.15f ) * 0.0085f * ML_CFG_DYN_WIND_AMP;
				float TwistBarr = cos( Tb * 0.85f ) * 0.012f * ML_CFG_DYN_WIND_AMP;
				MaliangAtomDeformBarr( Pos, Nrm, Tan, 96.0f * bsB, 0.0012f, TwistBarr, BendCurv, float2( -45.0f * bsB, 65.0f * bsB ) );
			#endif
			#ifdef MALIANG_PAGE_CURL
				float Tp = MaliangTime() * ML_CFG_GLOBAL_SPEED;
				float CurlProg = 0.5f - 0.5f * cos( Tp * 0.65f );
				float4 CurlP = float4( lerp( 18.0f, -14.0f, CurlProg * saturate( ML_CFG_SCROLL_PROGRESS ) ), -28.0f, lerp( 0.92f, 0.36f, CurlProg ), 0.14f );
				MaliangAtomConePageCurl( CurlP, 0.22f, Pos, Nrm, Tan );
			#endif
			#ifdef MALIANG_PGA_SCREW
				float bsPg = max( ML_CFG_BODY_SCALE, 0.25f );
				float Tpg = MaliangTime() * ML_CFG_GLOBAL_SPEED;
				MaliangAtomPGAScrewMotor( float3( 0.0f, 112.0f * bsPg, 0.0f ), float3( 0.0f, 1.0f, 0.0f ), Tpg * 0.85f, sin( Tpg * 1.35f ) * 4.5f * bsPg, Pos, Nrm, Tan );
			#endif
		}

		void MaliangCometEmitterWithVel(
			float OrbitIdx,
			float R_orb,
			float Y_orb,
			float t,
			float BaseSpd,
			float TiltAmp,
			float BobAmp,
			out float3 PosOut,
			out float3 VelOut )
		{
			float Dir = ( frac( OrbitIdx * 0.5f ) < 0.25f ) ? 1.0f : -1.0f;
			float SpdVar = 0.82f + 0.42f * frac( OrbitIdx * 0.371f + 0.13f );
			float Omega = BaseSpd * SpdVar * Dir;
			float Ang = ( OrbitIdx * 1.256637f + 0.42f ) + t * Omega;
			float wb = 1.45f * SpdVar;
			float wy = 1.85f * SpdVar;
			float sA, cA, sB, cB, sT, cT, sY, cY;
			sincos( Ang, sA, cA );
			sincos( t * wb + OrbitIdx * 1.9f, sB, cB );
			sincos( Ang + OrbitIdx * 1.7f, sT, cT );
			sincos( t * wy + OrbitIdx * 2.3f, sY, cY );

			float R = R_orb * ( 1.0f + 0.11f * sB );
			float dR = ( 0.11f * R_orb * wb ) * cB;
			PosOut = float3( cA * R, Y_orb + sT * TiltAmp + sY * BobAmp, sA * R );
			VelOut = float3( dR * cA - R * Omega * sA, Omega * cT * TiltAmp + wy * cY * BobAmp, dR * sA + R * Omega * cA );
		}
	]]

	MainCode VS_maliang_standard
	{
		Input = "VS_INPUT_PDXMESHSTANDARD"
		Output = "VS_OUTPUT_MALIANG"
		Code
		[[
			PDX_MAIN
			{
				VS_INPUT_PDXMESH In = PdxMeshConvertInput( Input );
				float4x4 WorldMatrix = PdxMeshGetWorldMatrix( Input.InstanceIndices.y );

				float3 Pos = In.Position.xyz;
				float3 Nrm = In.Normal;
				float3 Tan = In.Tangent.xyz;

				#ifdef PDX_MESH_BLENDSHAPES
					ApplyBlendShapes( Pos, Nrm, Tan, In.BlendShapeInstanceIndex, In.ObjectInstanceIndex, In.VertexID );
				#endif

				MaliangSkinExactLBS( In, Input.InstanceIndices.x, Pos, Nrm, Tan );

				#ifdef PDX_MESH_UV1
					float2 UV1In = MaliangRecoverUV1( Input.UV1, Input.UV0 );
				#else
					float2 UV1In = vec2( 0.0f );
				#endif

				float HandSign = ( In.Tangent.w < 0.0f ) ? -1.0f : 1.0f;
				MaliangApplyMicroMotion( UV1In, Input.UV0, WorldMatrix, HandSign, Pos, Nrm, Tan );

				float4 WorldPos = mul( WorldMatrix, float4( Pos, 1.0f ) );
				float3x3 W3 = CastTo3x3( WorldMatrix );
				float3 WN = MaliangTransformNormalWorld( WorldMatrix, Nrm );
				float3 WT = MaliangSafeNormalize( mul( W3, Tan ), float3( 1.0f, 0.0f, 0.0f ) );
				float3 WTFb = ( abs( WN.y ) < 0.99f ) ? float3( 0.0f, 1.0f, 0.0f ) : float3( 1.0f, 0.0f, 0.0f );
				WT = MaliangSafeNormalize( WT - WN * dot( WT, WN ), MaliangSafeNormalize( cross( WTFb, WN ), float3( 1.0f, 0.0f, 0.0f ) ) );
				float3 WB = cross( WN, WT ) * HandSign;

				VS_OUTPUT_MALIANG Out;
				float invW33 = 1.0f / max( abs( GetMatrixData( WorldMatrix, 3, 3 ) ), 1e-6f );
				Out.WorldSpacePos = WorldPos.xyz * invW33;
				Out.Position = FixProjectionAndMul( ViewProjectionMatrix, WorldPos );
				Out.Normal = WN;
				Out.Tangent = WT;
				Out.Bitangent = WB;
				Out.UV0 = Input.UV0;
				Out.UV1 = UV1In;
				#ifdef MALIANG_VAT_PBR
					Out.UV2 = MaliangUnpackQuant8x2( UV1In.y );
				#elif defined( PDX_MESH_UV2 )
					Out.UV2 = Input.UV2;
				#else
					Out.UV2 = UV1In;
				#endif
				Out.InstanceIndex = Input.InstanceIndices.y;
				return Out;
			}
		]]
	}

	MainCode VS_maliang_shadow
	{
		Input = "VS_INPUT_PDXMESHSTANDARD"
		Output = "VS_OUTPUT_PDXMESHSHADOWSTANDARD"
		Code
		[[
			PDX_MAIN
			{
				VS_INPUT_PDXMESH In = PdxMeshConvertInput( Input );
				float4x4 WorldMatrix = PdxMeshGetWorldMatrix( Input.InstanceIndices.y );
				float3 Pos = In.Position.xyz;
				float3 Nrm = In.Normal;
				float3 Tan = In.Tangent.xyz;

				#if defined( MALIANG_CLOTH_DYN ) || defined( MALIANG_SHATTER_FX ) || defined( MALIANG_DQS_SKIN )
					#ifdef PDX_MESH_BLENDSHAPES
						ApplyBlendShapes( Pos, Nrm, Tan, In.BlendShapeInstanceIndex, In.ObjectInstanceIndex, In.VertexID );
					#endif
					MaliangSkinExactLBS( In, Input.InstanceIndices.x, Pos, Nrm, Tan );
				#else
					#ifdef PDX_MESH_BLENDSHAPES
						ApplyBlendShapesPositionOnly( Pos, In.BlendShapeInstanceIndex, In.ObjectInstanceIndex, In.VertexID );
					#endif
					MaliangSkinPosOnly( In, Input.InstanceIndices.x, Pos );
				#endif

				#ifdef PDX_MESH_UV1
					float2 UV1In = MaliangRecoverUV1( Input.UV1, Input.UV0 );
				#else
					float2 UV1In = vec2( 0.0f );
				#endif
				float HandSignS = ( In.Tangent.w < 0.0f ) ? -1.0f : 1.0f;
				MaliangApplyMicroMotion( UV1In, Input.UV0, WorldMatrix, HandSignS, Pos, Nrm, Tan );

				VS_OUTPUT_PDXMESHSHADOWSTANDARD Out;
				Out.Position = FixProjectionAndMul( ViewProjectionMatrix, mul( WorldMatrix, float4( Pos, 1.0f ) ) );
				Out.UV_InstanceIndex.xy = Input.UV0;
				Out.UV_InstanceIndex.z = float( Input.InstanceIndices.y );
				return Out;
			}
		]]
	}

	MainCode VS_maliang_shadow_clip
	{
		Input = "VS_INPUT_PDXMESHSTANDARD"
		Output = "VS_OUTPUT_MALIANG"
		Code
		[[
			PDX_MAIN
			{
				VS_INPUT_PDXMESH In = PdxMeshConvertInput( Input );
				float4x4 WorldMatrix = PdxMeshGetWorldMatrix( Input.InstanceIndices.y );
				float3 Pos = In.Position.xyz;
				float3 Nrm = In.Normal;
				float3 Tan = In.Tangent.xyz;
				#if defined( MALIANG_CLOTH_DYN ) || defined( MALIANG_SHATTER_FX ) || defined( MALIANG_DQS_SKIN )
					#ifdef PDX_MESH_BLENDSHAPES
						ApplyBlendShapes( Pos, Nrm, Tan, In.BlendShapeInstanceIndex, In.ObjectInstanceIndex, In.VertexID );
					#endif
					MaliangSkinExactLBS( In, Input.InstanceIndices.x, Pos, Nrm, Tan );
				#else
					#ifdef PDX_MESH_BLENDSHAPES
						ApplyBlendShapesPositionOnly( Pos, In.BlendShapeInstanceIndex, In.ObjectInstanceIndex, In.VertexID );
					#endif
					MaliangSkinPosOnly( In, Input.InstanceIndices.x, Pos );
				#endif
				#ifdef PDX_MESH_UV1
					float2 UV1In = MaliangRecoverUV1( Input.UV1, Input.UV0 );
				#else
					float2 UV1In = vec2( 0.0f );
				#endif
				float HandSignS = ( In.Tangent.w < 0.0f ) ? -1.0f : 1.0f;
				MaliangApplyMicroMotion( UV1In, Input.UV0, WorldMatrix, HandSignS, Pos, Nrm, Tan );
				float4 WorldPos = mul( WorldMatrix, float4( Pos, 1.0f ) );
				VS_OUTPUT_MALIANG Out;
				Out.WorldSpacePos = WorldPos.xyz;
				Out.Position = FixProjectionAndMul( ViewProjectionMatrix, WorldPos );
				Out.Normal = float3( 0.0f, 1.0f, 0.0f );
				Out.Tangent = float3( 1.0f, 0.0f, 0.0f );
				Out.Bitangent = float3( 0.0f, 0.0f, 1.0f );
				Out.UV0 = Input.UV0;
				Out.UV1 = UV1In;
				Out.UV2 = vec2( 0.0f );
				Out.InstanceIndex = Input.InstanceIndices.y;
				return Out;
			}
		]]
	}

	MainCode VS_maliang_mesh_anim
	{
		Input = "VS_INPUT_PDXMESHSTANDARD"
		Output = "VS_OUTPUT_MALIANG"
		Code
		[[
			PDX_MAIN
			{
				VS_OUTPUT_MALIANG Out;
				#ifdef PDX_MESH_UV1
					float2 UV1In = MaliangRecoverUV1( Input.UV1, Input.UV0 );
				#else
					float2 UV1In = vec2( 0.0f );
				#endif
				Out.UV0 = Input.UV0;
				Out.UV1 = UV1In;
				Out.InstanceIndex = Input.InstanceIndices.y;

				float T = MaliangTime() * ML_CFG_GLOBAL_SPEED;
				float bsA = max( ML_CFG_BODY_SCALE, 0.25f );
				float3 LP = Input.Position.xyz;
				float3 LN = Input.Normal.xyz;
				#ifdef PDX_MESH_TANGENTS
					float3 LT = Input.Tangent.xyz;
					float HandSignA = ( Input.Tangent.w < 0.0f ) ? -1.0f : 1.0f;
				#else
					float3 LT = ( abs( LN.y ) < 0.99f ) ? MaliangSafeNormalize( cross( float3( 0.0f, 1.0f, 0.0f ), LN ), float3( 1.0f, 0.0f, 0.0f ) ) : float3( 1.0f, 0.0f, 0.0f );
					float HandSignA = 1.0f;
				#endif
				float2 UV2Out = float2( 1.0f, UV1In.x );

				#ifdef MALIANG_VS_ARMILLARY
					float PivotY = 94.0f * bsA;
					float RingId = UV1In.x;
					LP.y -= PivotY;
					float aY = T * ( ( RingId < 0.25f ) ? 0.34f : ( ( RingId < 0.75f ) ? -0.46f : 0.52f ) );
					float aX = ( RingId < 0.25f ) ? 0.0f : ( ( RingId < 0.75f ) ? ( T * 0.32f ) : ( -T * 0.24f ) );
					float aZ = ( RingId > 0.75f ) ? ( T * 0.38f ) : 0.0f;
					float sx, cx, sz, cz, sy, cy;
					sincos( aX, sx, cx ); sincos( aZ, sz, cz ); sincos( aY, sy, cy );
					LP = MaliangRotY( MaliangRotZ( MaliangRotX( LP, cx, sx ), cz, sz ), cy, sy );
					LN = MaliangRotY( MaliangRotZ( MaliangRotX( LN, cx, sx ), cz, sz ), cy, sy );
					LT = MaliangRotY( MaliangRotZ( MaliangRotX( LT, cx, sx ), cz, sz ), cy, sy );
					LP.y += PivotY;
					UV2Out = float2( 0.90f + 0.10f * sin( T * 2.4f + RingId * 6.0f ), RingId );
				#elif defined( MALIANG_VS_DRAGON )
					float S = UV1In.x;
					float Flex = saturate( UV1In.y );
					float WavePhase = S * 7.8f + T * 4.2f;
					float sW, cW, sWy, cWy;
					sincos( WavePhase, sW, cW );
					sincos( WavePhase * 0.90f, sWy, cWy );

					float RadLen = max( length( LP.xz ), 1.0f );
					float2 RadDir = LP.xz / RadLen;
					float3 SpineT0 = MaliangSafeNormalize( float3( -RadDir.y, 0.14f, RadDir.x ), float3( 1.0f, 0.0f, 0.0f ) );
					float3 dDelta_dS = float3( RadDir.x * ( 34.32f * cW * Flex ), -25.27f * sWy * Flex, RadDir.y * ( 34.32f * cW * Flex ) );
					float3 SpineT1 = MaliangSafeNormalize( SpineT0 * 165.0f + dDelta_dS, SpineT0 );
					LN = MaliangSafeNormalize( MaliangRodriguesRMF( SpineT0, SpineT1, LN ), LN );
					LT = MaliangSafeNormalize( MaliangRodriguesRMF( SpineT0, SpineT1, LT ), LT );

					LP.xz += RadDir * ( sW * ( 4.4f * Flex ) );
					LP.y += cWy * ( 3.6f * Flex );

					float Ang = T * 0.78f + sin( T * 1.35f ) * 0.11f;
					float SwoopY = ( 1.0f - cos( Ang + 0.85f ) ) * 27.5f * bsA + sin( T * 1.95f ) * 2.0f * bsA;
					float BankT = sin( Ang ) * 0.11f;
					float PitchT = -cos( Ang + 0.35f ) * 0.08f;
					float PivotY = 144.0f * bsA;
					LP.y -= PivotY;

					float sp, cp, sr, cr, sa, ca;
					sincos( PitchT, sp, cp ); sincos( BankT, sr, cr ); sincos( Ang, sa, ca );
					LP = MaliangRotY( MaliangRotZ( MaliangRotX( LP, cp, sp ), cr, sr ), ca, sa );
					LN = MaliangRotY( MaliangRotZ( MaliangRotX( LN, cp, sp ), cr, sr ), ca, sa );
					LT = MaliangRotY( MaliangRotZ( MaliangRotX( LT, cp, sp ), cr, sr ), ca, sa );
					LP.y += PivotY + SwoopY;
					UV2Out = float2( 0.90f + 0.10f * sin( T * 2.8f + S * 5.6f ), S );
				#elif defined( MALIANG_VS_LEAF )
					float Phase = UV1In.x;
					float Seed  = UV1In.y;
					float SpeedVar = 0.74f + 0.52f * Seed;
					float Life = frac( T * 0.155f * SpeedVar + Phase );
					float Fade = smoothstep( 0.0f, 0.14f, Life ) * ( 1.0f - smoothstep( 0.80f, 1.0f, Life ) );
					if ( Fade < 0.015f )
					{
						Out.WorldSpacePos = vec3( 0.0f );
						Out.Normal = float3( 0.0f, 1.0f, 0.0f );
						Out.Tangent = float3( 1.0f, 0.0f, 0.0f );
						Out.Bitangent = float3( 0.0f, 0.0f, 1.0f );
						Out.UV2 = vec2( 0.0f );
						Out.Position = float4( 0.0f, 0.0f, -2.0f, 1.0f );
						return Out;
					}
					float Fl = sin( T * 4.2f + Phase * 31.0f ) * 0.45f;
					float Sf, Cf;
					sincos( Fl, Sf, Cf );
					float3 BitL = MaliangSafeNormalize( cross( LN, LT ) * HandSignA, float3( 0.0f, 0.0f, 1.0f ) );
					float2 LeafUV = Input.UV0 - 0.5f;
					float3 LeafOff = ( LT * LeafUV.x + BitL * LeafUV.y ) * 3.0f;
					float3 LeafPiv = LP - LeafOff;
					LP = LeafPiv + MaliangRotZ( LeafOff, Cf, Sf );
					LN = MaliangSafeNormalize( MaliangRotZ( LN, Cf, Sf ), LN );
					LT = MaliangSafeNormalize( MaliangRotZ( LT, Cf, Sf ), LT );
					LP += float3(
						( Life - 0.5f ) * -52.0f + sin( T * ( 1.6f * SpeedVar ) + Phase * 25.0f ) * 11.0f,
						( 0.5f - Life ) * 118.0f + sin( T * 4.5f + Phase * 31.0f ) * 1.15f,
						cos( T * ( 1.3f * SpeedVar ) + Seed * 19.0f ) * 4.5f
					) * bsA;
					UV2Out = float2( saturate( Fade ), saturate( Life ) );
				#elif defined( MALIANG_SLICER_POP )
					float SliceId = saturate( UV1In.x );
					float Wave = MaliangStaggerEase( T, 0.34f, SliceId, ML_CFG_DELAY_STEP, ML_CFG_BEZIER_P1, ML_CFG_BEZIER_P2 );
					float SideS = ( frac( SliceId * 17.3f ) > 0.5f ) ? 1.0f : -1.0f;
					float SlAng = Wave * 0.42f * SideS;
					float sSl, cSl;
					sincos( SlAng, sSl, cSl );
					float3 SlicePiv = float3( 0.0f, LP.y, 0.0f );
					LP = SlicePiv + MaliangRotZ( LP - SlicePiv, cSl, sSl );
					LP += LN * ( ML_CFG_SLICER_SPREAD * 0.55f * Wave ) + float3( SideS * ML_CFG_SLICER_SPREAD * 0.65f * Wave, sin( SliceId * 12.566f + T * 1.8f ) * ( ML_CFG_SLICER_SPREAD * 0.25f * Wave ), 0.0f );
					LN = MaliangSafeNormalize( MaliangRotZ( LN, cSl, sSl ), LN );
					LT = MaliangSafeNormalize( MaliangRotZ( LT, cSl, sSl ), LT );
					UV2Out = float2( 0.85f + 0.15f * Wave, SliceId );
				#elif defined( MALIANG_BEZIER_PATH )
					float IdB = saturate( UV1In.x );
					float Cycle = frac( T * 0.22f + IdB * ( 0.35f + ML_CFG_DELAY_STEP ) );
					float HalfSeg = step( 0.5f, Cycle );
					float SegU = MaliangCubicBezier1D( frac( Cycle * 2.0f ), ML_CFG_BEZIER_P1, ML_CFG_BEZIER_P2 );
					float ROrb = ( 44.0f + 16.0f * UV1In.y ) * bsA;
					float3 B0 = float3( -ROrb, 94.0f * bsA, -14.0f * bsA );
					float3 B1 = float3( -ROrb * 0.35f, 148.0f * bsA, 34.0f * bsA );
					float3 B2 = float3(  ROrb * 0.35f, 152.0f * bsA, 34.0f * bsA );
					float3 B3 = float3(  ROrb, 96.0f * bsA, -14.0f * bsA );
					float3 Q0 = ( HalfSeg < 0.5f ) ? B0 : B3;
					float3 Q1 = ( HalfSeg < 0.5f ) ? B1 : float3(  ROrb * 0.45f, 66.0f * bsA, -26.0f * bsA );
					float3 Q2 = ( HalfSeg < 0.5f ) ? B2 : float3( -ROrb * 0.45f, 68.0f * bsA, -26.0f * bsA );
					float3 Q3 = ( HalfSeg < 0.5f ) ? B3 : B0;
					float3 PathP = MaliangCubicBezier3D( SegU, Q0, Q1, Q2, Q3 );
					float3 PathT = MaliangSafeNormalize( MaliangCubicBezier3DTangent( SegU, Q0, Q1, Q2, Q3 ), float3( 1.0f, 0.0f, 0.0f ) );
					float YawB = MaliangSafeAtan2( PathT.x, PathT.z );
					float sYb, cYb;
					sincos( YawB, sYb, cYb );
					LP = MaliangRotY( LP, cYb, sYb ) + PathP;
					LN = MaliangRotY( LN, cYb, sYb );
					LT = MaliangRotY( LT, cYb, sYb );
					UV2Out = float2( 0.88f + 0.12f * sin( SegU * 3.14159265f ), IdB );
				#else
					#if defined( MALIANG_ORBIT_SPD )
						float OrbitSpeed = MALIANG_ORBIT_SPD;
					#else
						float OrbitSpeed = 0.28f;
					#endif
					#if defined( MALIANG_BOB_AMP )
						float BobAmp = MALIANG_BOB_AMP;
					#else
						float BobAmp = 3.4f;
					#endif
					#if defined( MALIANG_BOB_SPD )
						float BobSpeed = MALIANG_BOB_SPD;
					#else
						float BobSpeed = 1.85f;
					#endif
					float Phase = UV1In.x * 6.2831853f;
					#ifdef MALIANG_LOTUS_BREATHE
						float Br = 1.0f + 0.075f * sin( T * BobSpeed + Phase );
						LP.xz *= Br;
						LP.y += sin( T * BobSpeed + Phase ) * ( BobAmp * UV1In.y );
					#else
						LP.y += sin( T * BobSpeed + Phase ) * BobAmp;
					#endif
					float Ang = T * OrbitSpeed;
					float Sa, Ca;
					sincos( Ang, Sa, Ca );
					LP = MaliangRotY( LP, Ca, Sa );
					LN = MaliangRotY( LN, Ca, Sa );
					LT = MaliangRotY( LT, Ca, Sa );
					UV2Out = float2( 0.88f + 0.12f * sin( T * 2.8f + Phase ), UV1In.x );
				#endif

				#ifdef MALIANG_TWIST_DEFORM
					float3 OrigP = LP;
					LP = MaliangTwistDeform( OrigP, 114.0f * bsA, ML_CFG_TWIST_RATE, T * 0.45f );
					LN = MaliangTwistNormalExact( OrigP, LN, 114.0f * bsA, ML_CFG_TWIST_RATE, T * 0.45f );
					LT = MaliangTwistTangentExact( OrigP, LT, 114.0f * bsA, ML_CFG_TWIST_RATE, T * 0.45f );
				#endif

				float4x4 WorldMatrix = PdxMeshGetWorldMatrix( Input.InstanceIndices.y );
				#ifdef MALIANG_HAND_UP
					float3 HoverOrigin, CamRightH, WorldUpH, CamFwdH;
					float AvgScale;
					MaliangHandFrame( WorldMatrix, HoverOrigin, CamRightH, WorldUpH, CamFwdH, AvgScale );
					float4 WorldPos = float4( HoverOrigin + ( CamRightH * LP.x + WorldUpH * LP.y + CamFwdH * LP.z ) * AvgScale, 1.0f );
					float3 WN = MaliangSafeNormalize( CamRightH * LN.x + WorldUpH * LN.y + CamFwdH * LN.z, float3( 0.0f, 1.0f, 0.0f ) );
					float3 WT = MaliangSafeNormalize( CamRightH * LT.x + WorldUpH * LT.y + CamFwdH * LT.z, float3( 1.0f, 0.0f, 0.0f ) );
				#else
					float4 WorldPos = mul( WorldMatrix, float4( LP, 1.0f ) );
					float3x3 W3 = CastTo3x3( WorldMatrix );
					float3 WN = MaliangTransformNormalWorld( WorldMatrix, LN );
					float3 WT = MaliangSafeNormalize( mul( W3, LT ), float3( 1.0f, 0.0f, 0.0f ) );
				#endif
				float3 WTFbA = ( abs( WN.y ) < 0.99f ) ? float3( 0.0f, 1.0f, 0.0f ) : float3( 1.0f, 0.0f, 0.0f );
				WT = MaliangSafeNormalize( WT - WN * dot( WT, WN ), MaliangSafeNormalize( cross( WTFbA, WN ), float3( 1.0f, 0.0f, 0.0f ) ) );
				float3 WB = cross( WN, WT ) * HandSignA;

				Out.WorldSpacePos = WorldPos.xyz;
				Out.Normal = WN;
				Out.Tangent = WT;
				Out.Bitangent = WB;
				Out.UV2 = UV2Out;
				Out.Position = FixProjectionAndMul( ViewProjectionMatrix, WorldPos );
				return Out;
			}
		]]
	}

	MainCode VS_maliang_mesh_anim_shadow
	{
		Input = "VS_INPUT_PDXMESHSTANDARD"
		Output = "VS_OUTPUT_PDXMESHSHADOWSTANDARD"
		Code
		[[
			PDX_MAIN
			{
				#ifdef PDX_MESH_UV1
					float2 UV1In = MaliangRecoverUV1( Input.UV1, Input.UV0 );
				#else
					float2 UV1In = vec2( 0.0f );
				#endif
				float T = MaliangTime() * ML_CFG_GLOBAL_SPEED;
				float bsA = max( ML_CFG_BODY_SCALE, 0.25f );
				float3 LP = Input.Position.xyz;
				float3 LN = Input.Normal.xyz;
				#ifdef PDX_MESH_TANGENTS
					float3 LT = Input.Tangent.xyz;
					float HandSignA = ( Input.Tangent.w < 0.0f ) ? -1.0f : 1.0f;
				#else
					float3 LT = float3( 1.0f, 0.0f, 0.0f );
					float HandSignA = 1.0f;
				#endif

				#ifdef MALIANG_VS_ARMILLARY
					float PivotY = 94.0f * bsA;
					float RingId = UV1In.x;
					LP.y -= PivotY;
					float aY = T * ( ( RingId < 0.25f ) ? 0.34f : ( ( RingId < 0.75f ) ? -0.46f : 0.52f ) );
					float aX = ( RingId < 0.25f ) ? 0.0f : ( ( RingId < 0.75f ) ? ( T * 0.32f ) : ( -T * 0.24f ) );
					float aZ = ( RingId > 0.75f ) ? ( T * 0.38f ) : 0.0f;
					float sx, cx, sz, cz, sy, cy;
					sincos( aX, sx, cx ); sincos( aZ, sz, cz ); sincos( aY, sy, cy );
					LP = MaliangRotY( MaliangRotZ( MaliangRotX( LP, cx, sx ), cz, sz ), cy, sy );
					LP.y += PivotY;
				#elif defined( MALIANG_VS_DRAGON )
					float S = UV1In.x;
					float Flex = saturate( UV1In.y );
					float WavePhase = S * 7.8f + T * 4.2f;
					float sW, cW, sWy, cWy;
					sincos( WavePhase, sW, cW );
					sincos( WavePhase * 0.90f, sWy, cWy );
					float RadLen = max( length( LP.xz ), 1.0f );
					float2 RadDir = LP.xz / RadLen;
					LP.xz += RadDir * ( sW * ( 4.4f * Flex ) );
					LP.y += cWy * ( 3.6f * Flex );
					float Ang = T * 0.78f + sin( T * 1.35f ) * 0.11f;
					float SwoopY = ( 1.0f - cos( Ang + 0.85f ) ) * 27.5f * bsA + sin( T * 1.95f ) * 2.0f * bsA;
					float BankT = sin( Ang ) * 0.11f;
					float PitchT = -cos( Ang + 0.35f ) * 0.08f;
					float PivotY = 144.0f * bsA;
					LP.y -= PivotY;
					float sp, cp, sr, cr, sa, ca;
					sincos( PitchT, sp, cp ); sincos( BankT, sr, cr ); sincos( Ang, sa, ca );
					LP = MaliangRotY( MaliangRotZ( MaliangRotX( LP, cp, sp ), cr, sr ), ca, sa );
					LP.y += PivotY + SwoopY;
				#elif defined( MALIANG_VS_LEAF )
					float Phase = UV1In.x;
					float Seed  = UV1In.y;
					float SpeedVar = 0.74f + 0.52f * Seed;
					float Life = frac( T * 0.155f * SpeedVar + Phase );
					float Fade = smoothstep( 0.0f, 0.14f, Life ) * ( 1.0f - smoothstep( 0.80f, 1.0f, Life ) );
					if ( Fade < 0.015f )
					{
						VS_OUTPUT_PDXMESHSHADOWSTANDARD OutZ;
						OutZ.Position = float4( 0.0f, 0.0f, -2.0f, 1.0f );
						OutZ.UV_InstanceIndex = float3( Input.UV0, float( Input.InstanceIndices.y ) );
						return OutZ;
					}
					float Fl = sin( T * 4.2f + Phase * 31.0f ) * 0.45f;
					float Sf, Cf;
					sincos( Fl, Sf, Cf );
					float3 BitL = MaliangSafeNormalize( cross( LN, LT ) * HandSignA, float3( 0.0f, 0.0f, 1.0f ) );
					float2 LeafUV = Input.UV0 - 0.5f;
					float3 LeafOff = ( LT * LeafUV.x + BitL * LeafUV.y ) * 3.0f;
					LP = ( LP - LeafOff ) + MaliangRotZ( LeafOff, Cf, Sf );
					LP += float3(
						( Life - 0.5f ) * -52.0f + sin( T * ( 1.6f * SpeedVar ) + Phase * 25.0f ) * 11.0f,
						( 0.5f - Life ) * 118.0f + sin( T * 4.5f + Phase * 31.0f ) * 1.15f,
						cos( T * ( 1.3f * SpeedVar ) + Seed * 19.0f ) * 4.5f
					) * bsA;
				#elif defined( MALIANG_SLICER_POP )
					float SliceId = saturate( UV1In.x );
					float Wave = MaliangStaggerEase( T, 0.34f, SliceId, ML_CFG_DELAY_STEP, ML_CFG_BEZIER_P1, ML_CFG_BEZIER_P2 );
					float SideS = ( frac( SliceId * 17.3f ) > 0.5f ) ? 1.0f : -1.0f;
					float SlAng = Wave * 0.42f * SideS;
					float sSl, cSl;
					sincos( SlAng, sSl, cSl );
					float3 SlicePiv = float3( 0.0f, LP.y, 0.0f );
					LP = SlicePiv + MaliangRotZ( LP - SlicePiv, cSl, sSl );
					LP += LN * ( ML_CFG_SLICER_SPREAD * 0.55f * Wave ) + float3( SideS * ML_CFG_SLICER_SPREAD * 0.65f * Wave, sin( SliceId * 12.566f + T * 1.8f ) * ( ML_CFG_SLICER_SPREAD * 0.25f * Wave ), 0.0f );
				#elif defined( MALIANG_BEZIER_PATH )
					float IdB = saturate( UV1In.x );
					float Cycle = frac( T * 0.22f + IdB * ( 0.35f + ML_CFG_DELAY_STEP ) );
					float HalfSeg = step( 0.5f, Cycle );
					float SegU = MaliangCubicBezier1D( frac( Cycle * 2.0f ), ML_CFG_BEZIER_P1, ML_CFG_BEZIER_P2 );
					float ROrb = ( 44.0f + 16.0f * UV1In.y ) * bsA;
					float3 B0 = float3( -ROrb, 94.0f * bsA, -14.0f * bsA );
					float3 B1 = float3( -ROrb * 0.35f, 148.0f * bsA, 34.0f * bsA );
					float3 B2 = float3(  ROrb * 0.35f, 152.0f * bsA, 34.0f * bsA );
					float3 B3 = float3(  ROrb, 96.0f * bsA, -14.0f * bsA );
					float3 Q0 = ( HalfSeg < 0.5f ) ? B0 : B3;
					float3 Q1 = ( HalfSeg < 0.5f ) ? B1 : float3(  ROrb * 0.45f, 66.0f * bsA, -26.0f * bsA );
					float3 Q2 = ( HalfSeg < 0.5f ) ? B2 : float3( -ROrb * 0.45f, 68.0f * bsA, -26.0f * bsA );
					float3 Q3 = ( HalfSeg < 0.5f ) ? B3 : B0;
					float3 PathP = MaliangCubicBezier3D( SegU, Q0, Q1, Q2, Q3 );
					float3 PathT = MaliangSafeNormalize( MaliangCubicBezier3DTangent( SegU, Q0, Q1, Q2, Q3 ), float3( 1.0f, 0.0f, 0.0f ) );
					float YawB = MaliangSafeAtan2( PathT.x, PathT.z );
					float sYb, cYb;
					sincos( YawB, sYb, cYb );
					LP = MaliangRotY( LP, cYb, sYb ) + PathP;
				#else
					#if defined( MALIANG_ORBIT_SPD )
						float OrbitSpeed = MALIANG_ORBIT_SPD;
					#else
						float OrbitSpeed = 0.28f;
					#endif
					#if defined( MALIANG_BOB_AMP )
						float BobAmp = MALIANG_BOB_AMP;
					#else
						float BobAmp = 3.4f;
					#endif
					#if defined( MALIANG_BOB_SPD )
						float BobSpeed = MALIANG_BOB_SPD;
					#else
						float BobSpeed = 1.85f;
					#endif
					float Phase = UV1In.x * 6.2831853f;
					#ifdef MALIANG_LOTUS_BREATHE
						float Br = 1.0f + 0.075f * sin( T * BobSpeed + Phase );
						LP.xz *= Br;
						LP.y += sin( T * BobSpeed + Phase ) * ( BobAmp * UV1In.y );
					#else
						LP.y += sin( T * BobSpeed + Phase ) * BobAmp;
					#endif
					float Ang = T * OrbitSpeed;
					float Sa, Ca;
					sincos( Ang, Sa, Ca );
					LP = MaliangRotY( LP, Ca, Sa );
				#endif

				#ifdef MALIANG_TWIST_DEFORM
					LP = MaliangTwistDeform( LP, 114.0f * bsA, ML_CFG_TWIST_RATE, T * 0.45f );
				#endif

				float4x4 WorldMatrix = PdxMeshGetWorldMatrix( Input.InstanceIndices.y );
				#ifdef MALIANG_HAND_UP
					float3 HoverOrigin, CamRightH, WorldUpH, CamFwdH;
					float AvgScale;
					MaliangHandFrame( WorldMatrix, HoverOrigin, CamRightH, WorldUpH, CamFwdH, AvgScale );
					float4 WorldPos = float4( HoverOrigin + ( CamRightH * LP.x + WorldUpH * LP.y + CamFwdH * LP.z ) * AvgScale, 1.0f );
				#else
					float4 WorldPos = mul( WorldMatrix, float4( LP, 1.0f ) );
				#endif

				VS_OUTPUT_PDXMESHSHADOWSTANDARD Out;
				Out.Position = FixProjectionAndMul( ViewProjectionMatrix, WorldPos );
				Out.UV_InstanceIndex.xy = Input.UV0;
				Out.UV_InstanceIndex.z = float( Input.InstanceIndices.y );
				return Out;
			}
		]]
	}

	MainCode VS_maliang_ribbon
	{
		Input = "VS_INPUT_PDXMESHSTANDARD"
		Output = "VS_OUTPUT_MALIANG"
		Code
		[[
			PDX_MAIN
			{
				VS_OUTPUT_MALIANG Out;
				float T = MaliangTime();
				#ifdef MALIANG_EYE_WISP
					VS_OUTPUT_PDXMESH Sk = PdxMeshVertexShaderStandard( Input );
					Out.UV0 = Sk.UV0;
					Out.UV1 = MaliangRecoverUV1( Sk.UV1, Sk.UV0 );
					Out.Normal = Sk.Normal;
					Out.Tangent = Sk.Tangent;
					Out.Bitangent = Sk.Bitangent;
					Out.InstanceIndex = Input.InstanceIndices.y;

					float u = saturate( Sk.UV0.x );
					float Ph = Out.UV1.x * 6.2831853f;
					float Side = ( Out.UV1.y > 0.5f ) ? 1.0f : -1.0f;

					float3 WorldPos = Sk.WorldSpacePos;
					float3 Fwd, Right, UpEye;
					MaliangBillboardBasis( WorldPos, Fwd, Right, UpEye );

					float W1 = sin( u * 8.2f - T * 5.2f + Ph ) * ( 0.85f * u );
					float W2 = cos( u * 5.8f - T * 3.9f + Ph * 1.3f ) * ( 0.52f * u );
					WorldPos += float3( 0.0f, W1 + u * 0.75f, 0.0f ) + Right * ( Side * W2 * 0.35f ) + Fwd * ( 0.45f * u );

					Out.WorldSpacePos = WorldPos;
					Out.UV2 = float2( 0.86f + 0.14f * sin( T * 4.2f + Ph ), u );
					Out.Position = FixProjectionAndMul( ViewProjectionMatrix, float4( WorldPos, 1.0f ) );
				#else
					#ifdef PDX_MESH_UV1
						float2 UV1In = MaliangRecoverUV1( Input.UV1, Input.UV0 );
					#else
						float2 UV1In = vec2( 0.0f );
					#endif
					Out.UV0 = Input.UV0;
					Out.UV1 = UV1In;
					Out.UV2 = float2( 1.0f, 0.0f );
					Out.InstanceIndex = Input.InstanceIndices.y;

					#if defined( MALIANG_WAVE_AMP )
						float WaveAmp = MALIANG_WAVE_AMP;
					#else
						float WaveAmp = 2.2f;
					#endif
					#if defined( MALIANG_WAVE_SPD )
						float WaveSpeed = MALIANG_WAVE_SPD;
					#else
						float WaveSpeed = 1.35f;
					#endif

					float3 LP = Input.Position.xyz;
					float3 LN = MaliangSafeNormalize( Input.Normal.xyz, float3( 0.0f, 1.0f, 0.0f ) );
					#ifdef PDX_MESH_TANGENTS
						float3 LT = MaliangSafeNormalize( Input.Tangent.xyz, float3( 1.0f, 0.0f, 0.0f ) );
						float HandSignR = ( Input.Tangent.w < 0.0f ) ? -1.0f : 1.0f;
					#else
						float3 LT = ( abs( LN.y ) < 0.99f ) ? MaliangSafeNormalize( cross( float3( 0.0f, 1.0f, 0.0f ), LN ), float3( 1.0f, 0.0f, 0.0f ) ) : float3( 1.0f, 0.0f, 0.0f );
						float HandSignR = 1.0f;
					#endif
					float Env = sin( Input.UV0.x * 3.14159265f );
					float dEnv = 3.14159265f * cos( Input.UV0.x * 3.14159265f );
					float Ph1 = Input.UV0.x * 6.2831853f - T * WaveSpeed + UV1In.x * 4.0f;
					float Ph2 = Input.UV0.x * 12.56637f - T * ( WaveSpeed * 1.65f ) + UV1In.y * 6.2831853f;
					float s1, c1, s2, c2;
					sincos( Ph1, s1, c1 );
					sincos( Ph2, s2, c2 );

					float dN = ( s1 * 0.65f + c2 * 0.35f ) * WaveAmp * Env;
					float dNdU = ( dEnv * ( s1 * 0.65f + c2 * 0.35f ) + Env * ( c1 * 4.084f - s2 * 4.398f ) ) * WaveAmp;
					LP += LN * dN;
					LP.y += sin( Ph1 * 0.85f + Input.UV0.y * 3.14159f ) * ( WaveAmp * 0.45f * Env );

					float3 LB = MaliangSafeNormalize( cross( LN, LT ) * HandSignR, float3( 0.0f, 0.0f, 1.0f ) );
					LT = MaliangSafeNormalize( LT + LN * ( dNdU * 0.015f ), LT );
					LN = MaliangSafeNormalize( cross( LT, LB ) * HandSignR, LN );
					if ( dot( LN, Input.Normal.xyz ) < 0.0f ) { LN = -LN; }

					float4x4 WorldMatrix = PdxMeshGetWorldMatrix( Input.InstanceIndices.y );
					float4 WorldPos = mul( WorldMatrix, float4( LP, 1.0f ) );
					float3x3 W3 = CastTo3x3( WorldMatrix );
					Out.WorldSpacePos = WorldPos.xyz;
					Out.Normal = MaliangTransformNormalWorld( WorldMatrix, LN );
					Out.Tangent = LP;
					Out.Bitangent = cross( Out.Normal, MaliangSafeNormalize( mul( W3, LT ), float3( 1.0f, 0.0f, 0.0f ) ) ) * HandSignR;
					Out.Position = FixProjectionAndMul( ViewProjectionMatrix, WorldPos );
				#endif
				return Out;
			}
		]]
	}

	MainCode VS_maliang_tao_knot
	{
		Input = "VS_INPUT_PDXMESHSTANDARD"
		Output = "VS_OUTPUT_MALIANG"
		Code
		[[
			PDX_MAIN
			{
				VS_OUTPUT_MALIANG Out;
				#ifdef PDX_MESH_UV1
					float2 UV1In = MaliangRecoverUV1( Input.UV1, Input.UV0 );
				#else
					float2 UV1In = vec2( 0.0f );
				#endif
				Out.UV0 = Input.UV0;
				Out.UV1 = UV1In;
				Out.InstanceIndex = Input.InstanceIndices.y;

				float bsK = max( ML_CFG_BODY_SCALE, 0.25f );
				float T = MaliangTime() * ML_CFG_GLOBAL_SPEED;
				float u = Input.UV0.x;
				float v = Input.UV0.y;
				float RibbonIdx = UV1In.x;
				float Phi = u * 6.2831853f + MaliangWrapPhase( T, 0.08276f ) + RibbonIdx * 2.0943951f;

				float s3, c3, s5, c5;
				sincos( 3.0f * Phi, s3, c3 );
				sincos( 5.0f * Phi, s5, c5 );
				float Rmaj = 28.0f * bsK;
				float Rmin = 9.5f * bsK;
				float Rad = Rmaj + Rmin * c5;
				float3 KnotCenter = float3( 0.0f, 114.0f * bsK, 0.0f );
				float3 CenterP = float3( Rad * c3, KnotCenter.y + Rmin * s5, Rad * s3 );
				float dRad = -5.0f * Rmin * s5;
				float3 TangCurve = MaliangSafeNormalize(
					float3( dRad * c3 - 3.0f * Rad * s3, 5.0f * Rmin * c5, dRad * s3 + 3.0f * Rad * c3 ),
					float3( 1.0f, 0.0f, 0.0f )
				);

				float TubeAng = v * 6.2831853f + Phi * 2.0f;
				float sV, cV;
				sincos( TubeAng, sV, cV );
				float TubeR = ( 2.6f + 0.85f * sin( Phi * 6.0f - T * 2.4f ) ) * bsK;
				float3 RadRef = MaliangSafeNormalize( CenterP - KnotCenter, float3( 1.0f, 0.0f, 0.0f ) );
				float3 FrameB = MaliangSafeNormalize( cross( TangCurve, RadRef ), float3( 0.0f, 1.0f, 0.0f ) );
				float3 FrameN = cross( FrameB, TangCurve );
				float3 CrossN = MaliangSafeNormalize( FrameN * cV + FrameB * sV, FrameN );
				float3 LP = CenterP + CrossN * TubeR;

				float4x4 WorldMatrix = PdxMeshGetWorldMatrix( Input.InstanceIndices.y );
				float4 WorldPos = mul( WorldMatrix, float4( LP, 1.0f ) );
				float3x3 W3 = CastTo3x3( WorldMatrix );
				float3 WN = MaliangTransformNormalWorld( WorldMatrix, CrossN );
				float3 WT = MaliangSafeNormalize( mul( W3, TangCurve ), float3( 1.0f, 0.0f, 0.0f ) );
				WT = MaliangSafeNormalize( WT - WN * dot( WT, WN ), float3( 1.0f, 0.0f, 0.0f ) );

				Out.WorldSpacePos = WorldPos.xyz;
				Out.Normal = WN;
				Out.Tangent = WT;
				Out.Bitangent = cross( WN, WT );
				Out.UV2 = float2( 0.88f + 0.12f * sin( Phi * 5.0f + T * 2.0f ), u );
				Out.Position = FixProjectionAndMul( ViewProjectionMatrix, WorldPos );
				return Out;
			}
		]]
	}

	MainCode VS_maliang_tao_knot_shadow
	{
		Input = "VS_INPUT_PDXMESHSTANDARD"
		Output = "VS_OUTPUT_PDXMESHSHADOWSTANDARD"
		Code
		[[
			PDX_MAIN
			{
				#ifdef PDX_MESH_UV1
					float2 UV1In = MaliangRecoverUV1( Input.UV1, Input.UV0 );
				#else
					float2 UV1In = vec2( 0.0f );
				#endif
				float bsK = max( ML_CFG_BODY_SCALE, 0.25f );
				float T = MaliangTime() * ML_CFG_GLOBAL_SPEED;
				float u = Input.UV0.x;
				float v = Input.UV0.y;
				float Phi = u * 6.2831853f + MaliangWrapPhase( T, 0.08276f ) + UV1In.x * 2.0943951f;
				float s3, c3, s5, c5;
				sincos( 3.0f * Phi, s3, c3 );
				sincos( 5.0f * Phi, s5, c5 );
				float Rmaj = 28.0f * bsK;
				float Rmin = 9.5f * bsK;
				float Rad = Rmaj + Rmin * c5;
				float3 KnotCenter = float3( 0.0f, 114.0f * bsK, 0.0f );
				float3 CenterP = float3( Rad * c3, KnotCenter.y + Rmin * s5, Rad * s3 );
				float dRad = -5.0f * Rmin * s5;
				float3 TangCurve = MaliangSafeNormalize(
					float3( dRad * c3 - 3.0f * Rad * s3, 5.0f * Rmin * c5, dRad * s3 + 3.0f * Rad * c3 ),
					float3( 1.0f, 0.0f, 0.0f )
				);
				float TubeAng = v * 6.2831853f + Phi * 2.0f;
				float sV, cV;
				sincos( TubeAng, sV, cV );
				float TubeR = ( 2.6f + 0.85f * sin( Phi * 6.0f - T * 2.4f ) ) * bsK;
				float3 RadRef = MaliangSafeNormalize( CenterP - KnotCenter, float3( 1.0f, 0.0f, 0.0f ) );
				float3 FrameB = MaliangSafeNormalize( cross( TangCurve, RadRef ), float3( 0.0f, 1.0f, 0.0f ) );
				float3 FrameN = cross( FrameB, TangCurve );
				float3 LP = CenterP + MaliangSafeNormalize( FrameN * cV + FrameB * sV, FrameN ) * TubeR;
				float4x4 WorldMatrix = PdxMeshGetWorldMatrix( Input.InstanceIndices.y );
				VS_OUTPUT_PDXMESHSHADOWSTANDARD Out;
				Out.Position = FixProjectionAndMul( ViewProjectionMatrix, mul( WorldMatrix, float4( LP, 1.0f ) ) );
				Out.UV_InstanceIndex.xy = Input.UV0;
				Out.UV_InstanceIndex.z = float( Input.InstanceIndices.y );
				return Out;
			}
		]]
	}

	MainCode VS_maliang_mir_surface
	{
		Input = "VS_INPUT_PDXMESHSTANDARD"
		Output = "VS_OUTPUT_MALIANG"
		Code
		[[
			PDX_MAIN
			{
				VS_OUTPUT_MALIANG Out;
				#ifdef PDX_MESH_UV1
					float2 UV1In = MaliangRecoverUV1( Input.UV1, Input.UV0 );
				#else
					float2 UV1In = vec2( 0.0f );
				#endif
				Out.UV0 = Input.UV0;
				Out.UV1 = UV1In;
				Out.InstanceIndex = Input.InstanceIndices.y;

				float T = MaliangTime() * ML_CFG_GLOBAL_SPEED;
				float3 LP = Input.Position.xyz;
				float3 LN = MaliangSafeNormalize( Input.Normal.xyz, float3( 0.0f, 1.0f, 0.0f ) );
				#ifdef PDX_MESH_TANGENTS
					float3 LT = MaliangSafeNormalize( Input.Tangent.xyz, float3( 1.0f, 0.0f, 0.0f ) );
				#else
					float3 LT = ( abs( LN.y ) < 0.99f ) ? MaliangSafeNormalize( cross( float3( 0.0f, 1.0f, 0.0f ), LN ), float3( 1.0f, 0.0f, 0.0f ) ) : float3( 1.0f, 0.0f, 0.0f );
				#endif

				float2 Q = Input.UV0 * 6.2831853f;
				float w1 = sin( Q.x * 2.0f + Q.y * 1.0f - T * 1.35f );
				float w2 = cos( Q.x * 3.0f - Q.y * 2.5f + T * 1.85f ) * 0.55f;
				float w3 = sin( ( Q.x + Q.y ) * 4.5f - T * 2.40f ) * 0.28f;
				float EdgeEnv = sin( saturate( Input.UV0.x ) * 3.14159265f ) * sin( saturate( Input.UV0.y ) * 3.14159265f );
				float HNorm = saturate( 0.5f + 0.30f * ( w1 + w2 + w3 ) );
				float DispH = ( w1 + w2 + w3 ) * ( 4.6f * ML_CFG_GLOBAL_TURBULENCE * ( 0.35f + 0.65f * EdgeEnv ) );
				LP += LN * DispH;

				float4x4 WorldMatrix = PdxMeshGetWorldMatrix( Input.InstanceIndices.y );
				float4 WorldPos = mul( WorldMatrix, float4( LP, 1.0f ) );
				float3x3 W3 = CastTo3x3( WorldMatrix );
				float3 WN = MaliangTransformNormalWorld( WorldMatrix, LN );
				float3 WT = MaliangSafeNormalize( mul( W3, LT ), float3( 1.0f, 0.0f, 0.0f ) );

				Out.WorldSpacePos = WorldPos.xyz;
				Out.Normal = WN;
				Out.Tangent = LP;
				Out.Bitangent = cross( WN, WT );
				Out.UV2 = float2( HNorm, EdgeEnv );
				Out.Position = FixProjectionAndMul( ViewProjectionMatrix, WorldPos );
				return Out;
			}
		]]
	}
}
