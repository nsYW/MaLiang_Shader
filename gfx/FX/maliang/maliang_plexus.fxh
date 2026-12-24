VertexShader =
{
	MainCode VS_maliang_plexus_nodes
	{
		Input = "VS_INPUT_PDXMESHSTANDARD"
		Output = "VS_OUTPUT_MALIANG"
		Code
		[[
			PDX_MAIN
			{
				VS_OUTPUT_MALIANG Out;
				#ifdef PDX_MESH_UV1
					float2 UV1In = Input.UV1;
				#else
					float2 UV1In = float2( 0.0f, 2.5f );
				#endif
				Out.UV0 = Input.UV0;
				Out.UV1 = UV1In;
				Out.InstanceIndex = Input.InstanceIndices.y;

				float T = MaliangTime();
				float2 Corner; float3 CenterPos; float2 BaseUV1;
				MaliangDecodeQuad( Input.Position.xyz, Input.Normal.xyz, UV1In, Corner, CenterPos, BaseUV1 );
				float4x4 WorldMatrix = PdxMeshGetWorldMatrix( Input.InstanceIndices.y );
				float AvgScale = MaliangAvgScale( WorldMatrix );

				#ifdef MALIANG_PLEXUS_BOUNCE
					float ModeId = 1.0f;
				#else
					float ModeId = 0.0f;
				#endif

				float HitFlash, LifeFade;
				float3 LiveP = MaliangPlexusTrajectory( CenterPos, T, ModeId, HitFlash, LifeFade );
				float3 HashKey = floor( CenterPos + 0.5f );
				float3 H = MaliangHash3( HashKey, frac( dot( HashKey, float3( 0.013f, 0.017f, 0.023f ) ) ), ModeId );

				float bsP = max( ML_CFG_BODY_SCALE, 0.25f );
				float FaceAvoid = 1.0f;
				#ifdef MALIANG_HEAD_SPACE
					float InFront = ( 1.0f - smoothstep( -26.0f * bsP, -4.0f * bsP, LiveP.z ) ) * ( 1.0f - smoothstep( 14.0f * bsP, 30.0f * bsP, abs( LiveP.x ) ) ) * smoothstep( -24.0f * bsP, -6.0f * bsP, LiveP.y ) * ( 1.0f - smoothstep( 18.0f * bsP, 34.0f * bsP, LiveP.y ) );
				#else
					float InFront = ( 1.0f - smoothstep( -26.0f * bsP, -4.0f * bsP, LiveP.z ) ) * ( 1.0f - smoothstep( 14.0f * bsP, 30.0f * bsP, abs( LiveP.x ) ) ) * smoothstep( 122.0f * bsP, 142.0f * bsP, LiveP.y ) * ( 1.0f - smoothstep( 168.0f * bsP, 188.0f * bsP, LiveP.y ) );
				#endif
				FaceAvoid = 1.0f - ML_CFG_FACE_AVOID_STRENGTH * InFront;
				float FinalOpacity = saturate( LifeFade * FaceAvoid );
				if ( FinalOpacity < 0.015f )
				{
					Out.WorldSpacePos = vec3( 0.0f );
					Out.Normal = H; Out.Tangent = vec3( 0.0f ); Out.Bitangent = vec3( 0.0f ); Out.UV2 = vec2( 0.0f );
					Out.Position = float4( 0.0f, 0.0f, -2.0f, 1.0f );
					return Out;
				}

				float3 ParticleWorld = mul( WorldMatrix, float4( LiveP, 1.0f ) ).xyz;
				float3 Forward, Right, Up;
				MaliangBillboardBasis( ParticleWorld, Forward, Right, Up );

				float Pulse = 0.86f + 0.22f * sin( T * ( 2.2f + 1.8f * H.y ) + H.x * 29.0f );
				float HalfSize = max( BaseUV1.y, 0.4f ) * AvgScale * ML_CFG_GLOBAL_SCALE * ML_CFG_SPARK_SCALE * Pulse * ( 1.0f + 0.28f * HitFlash );
				float3 FinalWorld = ParticleWorld + Right * ( Corner.x * HalfSize ) + Up * ( Corner.y * HalfSize );

				Out.WorldSpacePos = FinalWorld;
				Out.Normal = H;
				Out.Tangent = float3( HitFlash, BaseUV1.x, ModeId );
				Out.Bitangent = float3( Corner.x, Corner.y, 0.0f );
				Out.UV2 = float2( FinalOpacity, Pulse );
				Out.Position = FixProjectionAndMul( ViewProjectionMatrix, float4( FinalWorld, 1.0f ) );
				return Out;
			}
		]]
	}

	MainCode VS_maliang_plexus_edges
	{
		Input = "VS_INPUT_PDXMESHSTANDARD"
		Output = "VS_OUTPUT_MALIANG"
		Code
		[[
			PDX_MAIN
			{
				VS_OUTPUT_MALIANG Out;
				#ifdef PDX_MESH_UV1
					float2 UV1In = Input.UV1;
				#else
					float2 UV1In = float2( 20.0f, 0.5f );
				#endif
				Out.UV0 = Input.UV0;
				Out.UV1 = UV1In;
				Out.InstanceIndex = Input.InstanceIndices.y;

				float T = MaliangTime();
				float3 A0 = Input.Position.xyz;
				float3 B0 = A0 + normalize( Input.Normal.xyz ) * UV1In.x;

				#ifdef MALIANG_PLEXUS_BOUNCE
					float ModeId = 1.0f;
				#else
					float ModeId = 0.0f;
				#endif

				float FlashA, FadeA, FlashB, FadeB;
				float3 PA = MaliangPlexusTrajectory( A0, T, ModeId, FlashA, FadeA );
				float3 PB = MaliangPlexusTrajectory( B0, T, ModeId, FlashB, FadeB );
				float LiveDist = length( PB - PA );
				float MaxDist = max( ML_CFG_PLEXUS_LINE_DIST, 4.0f );
				float Prox = 1.0f - smoothstep( MaxDist * 0.20f, MaxDist, LiveDist );
				float EdgeFade = Prox * min( FadeA, FadeB );

				if ( LiveDist > MaxDist || EdgeFade < 0.015f )
				{
					Out.WorldSpacePos = vec3( 0.0f );
					Out.Normal = float3( 0.0f, 1.0f, 0.0f );
					Out.Tangent = vec3( 0.0f );
					Out.Bitangent = vec3( 0.0f );
					Out.UV2 = vec2( 0.0f );
					Out.Position = float4( 0.0f, 0.0f, -2.0f, 1.0f );
					return Out;
				}

				float4x4 WorldMatrix = PdxMeshGetWorldMatrix( Input.InstanceIndices.y );
				float AvgScale = MaliangAvgScale( WorldMatrix );
				float3 WA = mul( WorldMatrix, float4( PA, 1.0f ) ).xyz;
				float3 WB = mul( WorldMatrix, float4( PB, 1.0f ) ).xyz;

				float u = Input.UV0.x;
				float Side = ( Input.UV0.y > 0.5f ) ? 1.0f : -1.0f;
				float3 CenterW = lerp( WA, WB, u );
				float3 SegDir = MaliangSafeNormalize( WB - WA, float3( 0.0f, 1.0f, 0.0f ) );
				float3 ViewDir = MaliangSafeNormalize( CameraPosition - CenterW, float3( 0.0f, 0.0f, -1.0f ) );
				float3 RibSide = cross( SegDir, ViewDir );
				float RibLen = length( RibSide );
				float3 FallbackAxis = ( abs( SegDir.y ) < 0.99f ) ? float3( 0.0f, 1.0f, 0.0f ) : float3( 1.0f, 0.0f, 0.0f );
				RibSide = ( RibLen > 0.001f ) ? ( RibSide / RibLen ) : MaliangSafeNormalize( cross( SegDir, FallbackAxis ), float3( 1.0f, 0.0f, 0.0f ) );

				float HalfW = ML_CFG_PLEXUS_LINE_WIDTH * ( 0.42f + 0.72f * Prox ) * ML_CFG_GLOBAL_SCALE * AvgScale;
				float3 FinalWorld = CenterW + RibSide * ( Side * HalfW );

				float3 MidL = lerp( PA, PB, u );
				#ifdef MALIANG_HEAD_SPACE
					float SoftBody = MaliangSoftBodyFade( MidL, 1.0f, ML_CFG_SDF_SOFTNESS * 0.70f );
				#else
					float SoftBody = MaliangSoftBodyFade( MidL, 0.0f, ML_CFG_SDF_SOFTNESS * 0.70f );
				#endif

				Out.WorldSpacePos = FinalWorld;
				Out.Normal = float3( UV1In.y, Prox, max( FlashA, FlashB ) );
				Out.Tangent = MidL;
				Out.Bitangent = float3( Prox, LiveDist / MaxDist, ModeId );
				Out.UV2 = float2( saturate( EdgeFade * SoftBody ), u );
				Out.Position = FixProjectionAndMul( ViewProjectionMatrix, float4( FinalWorld, 1.0f ) );
				return Out;
			}
		]]
	}

	MainCode VS_maliang_plexus_facets
	{
		Input = "VS_INPUT_PDXMESHSTANDARD"
		Output = "VS_OUTPUT_MALIANG"
		Code
		[[
			PDX_MAIN
			{
				VS_OUTPUT_MALIANG Out;
				#ifdef PDX_MESH_UV1
					float2 UV1In = Input.UV1;
				#else
					float2 UV1In = float2( 24.0f, 24.0f );
				#endif
				Out.UV0 = Input.UV0;
				Out.UV1 = UV1In;
				Out.InstanceIndex = Input.InstanceIndices.y;

				float T = MaliangTime();
				float3 A0 = Input.Position.xyz;
				float3 B0 = A0 + MaliangSafeNormalize( Input.Normal.xyz, float3( 0.0f, 1.0f, 0.0f ) ) * UV1In.x;
				#ifdef PDX_MESH_TANGENTS
					float3 C0 = A0 + MaliangSafeNormalize( Input.Tangent.xyz, float3( 1.0f, 0.0f, 0.0f ) ) * UV1In.y;
				#else
					float3 C0 = A0 + float3( 1.0f, 0.0f, 0.0f ) * UV1In.y;
				#endif

				#ifdef MALIANG_PLEXUS_BOUNCE
					float ModeId = 1.0f;
				#else
					float ModeId = 0.0f;
				#endif

				float FlashA, FadeA, FlashB, FadeB, FlashC, FadeC;
				float3 PA = MaliangPlexusTrajectory( A0, T, ModeId, FlashA, FadeA );
				float3 PB = MaliangPlexusTrajectory( B0, T, ModeId, FlashB, FadeB );
				float3 PC = MaliangPlexusTrajectory( C0, T, ModeId, FlashC, FadeC );

				float dAB = length( PB - PA );
				float dBC = length( PC - PB );
				float dCA = length( PA - PC );
				float MaxEdge = max( dAB, max( dBC, dCA ) );
				float FacetDist = max( ML_CFG_PLEXUS_FACET_DIST, 4.0f );
				float Prox = 1.0f - smoothstep( FacetDist * 0.25f, FacetDist, MaxEdge );
				float TriFade = Prox * min( FadeA, min( FadeB, FadeC ) );

				if ( MaxEdge > FacetDist || TriFade < 0.015f || ML_CFG_PLEXUS_FACET_ALPHA < 0.01f )
				{
					Out.WorldSpacePos = vec3( 0.0f );
					Out.Normal = float3( 0.0f, 1.0f, 0.0f );
					Out.Tangent = vec3( 0.0f );
					Out.Bitangent = vec3( 0.0f );
					Out.UV2 = vec2( 0.0f );
					Out.Position = float4( 0.0f, 0.0f, -2.0f, 1.0f );
					return Out;
				}

				float4x4 WorldMatrix = PdxMeshGetWorldMatrix( Input.InstanceIndices.y );
				float3 WorldPos = mul( WorldMatrix, float4( PA, 1.0f ) ).xyz;
				float3 TriN = normalize( cross( PB - PA, PC - PA ) + float3( 0.0f, 0.0f, 0.0001f ) );
				float3 WorldN = normalize( mul( CastTo3x3( WorldMatrix ), TriN ) );
				float3 CentroidL = ( PA + PB + PC ) * 0.333333f;
				#ifdef MALIANG_HEAD_SPACE
					float SoftBody = MaliangSoftBodyFade( CentroidL, 1.0f, ML_CFG_SDF_SOFTNESS * 0.75f );
				#else
					float SoftBody = MaliangSoftBodyFade( CentroidL, 0.0f, ML_CFG_SDF_SOFTNESS * 0.75f );
				#endif

				Out.WorldSpacePos = WorldPos;
				Out.Normal = WorldN;
				Out.Tangent = CentroidL;
				Out.Bitangent = float3( Input.UV0.x, Input.UV0.y, saturate( 1.0f - Input.UV0.x - Input.UV0.y ) );
				Out.UV2 = float2( saturate( TriFade * SoftBody ), Prox );
				Out.Position = FixProjectionAndMul( ViewProjectionMatrix, float4( WorldPos, 1.0f ) );
				return Out;
			}
		]]
	}

	MainCode VS_maliang_aux_burst
	{
		Input = "VS_INPUT_PDXMESHSTANDARD"
		Output = "VS_OUTPUT_MALIANG"
		Code
		[[
			PDX_MAIN
			{
				VS_OUTPUT_MALIANG Out;
				#ifdef PDX_MESH_UV1
					float2 UV1In = Input.UV1;
				#else
					float2 UV1In = float2( 0.5f, 1.8f );
				#endif
				Out.UV0 = Input.UV0;
				Out.UV1 = UV1In;
				Out.InstanceIndex = Input.InstanceIndices.y;

				float T = MaliangTime();
				float2 Corner; float3 CenterPos; float2 BaseUV1;
				MaliangDecodeQuad( Input.Position.xyz, Input.Normal.xyz, UV1In, Corner, CenterPos, BaseUV1 );
				float4x4 WorldMatrix = PdxMeshGetWorldMatrix( Input.InstanceIndices.y );
				float AvgScale = MaliangAvgScale( WorldMatrix );

				float ParentFlash, ParentFade, FirstHitT, LocalT;
				MaliangPlexusTrajectoryEx( CenterPos, T, 1.0f, ParentFlash, ParentFade, FirstHitT, LocalT );

				float dt = LocalT - FirstHitT;
				float AuxDur = 1.15f;
				if ( dt <= 0.005f || dt >= AuxDur || FirstHitT > 20.0f || ML_CFG_AUX_BURST_SCALE < 0.02f || ML_CFG_PHYS_BOUNCE_ENABLE < 0.25f )
				{
					Out.WorldSpacePos = vec3( 0.0f );
					Out.Normal = vec3( 0.0f ); Out.Tangent = vec3( 0.0f ); Out.Bitangent = vec3( 0.0f ); Out.UV2 = vec2( 0.0f );
					Out.Position = float4( 0.0f, 0.0f, -2.0f, 1.0f );
					return Out;
				}

				float bsA = max( ML_CFG_BODY_SCALE, 0.25f );
				float3 HashKeyP = floor( CenterPos + 0.5f );
				float3 Hp = MaliangHash3( HashKeyP, frac( dot( HashKeyP, float3( 0.013f, 0.017f, 0.023f ) ) ), 1.0f );
				float CycleDurP = 4.2f + 1.4f * Hp.z;
				float tRate = max( 0.24f * ML_CFG_GLOBAL_SPEED * CycleDurP, 1e-4f );
				float DummyF, DummyFd, DummyH, DummyL;
				float3 LandP = MaliangPlexusTrajectoryEx( CenterPos, T - dt / tRate, 1.0f, DummyF, DummyFd, DummyH, DummyL );
				LandP.y = 7.0f * bsA;

				float ChildIdx = floor( BaseUV1.x + 0.0001f );
				float SeedFrac = frac( BaseUV1.x );
				float3 HashKey = floor( CenterPos + 0.5f );
				float3 Hc = MaliangHash3( HashKey, ChildIdx * 0.1667f, SeedFrac );

				float BurstScale = max( ML_CFG_AUX_BURST_SCALE, 0.05f );
				float Az = ChildIdx * 1.0471975f + ( Hc.x - 0.5f ) * 0.95f;
				float sAz, cAz;
				sincos( Az, sAz, cAz );
				float vH = ( 16.0f + 18.0f * Hc.y ) * BurstScale;
				float vUp = ( 28.0f + 24.0f * Hc.z ) * BurstScale;
				float gAux = max( ML_CFG_PHYS_GRAVITY, 12.0f ) * 0.92f;

				float AuxY = max( 0.0f, vUp * dt - 0.5f * gAux * dt * dt );
				float3 AuxP = LandP + float3( cAz * vH * dt, AuxY, sAz * vH * dt );
				float3 AuxVel = float3( cAz * vH, vUp - gAux * dt, sAz * vH );

				float uLife = saturate( dt / AuxDur );
				float AuxFade = smoothstep( 0.0f, 0.06f, uLife ) * ( 1.0f - smoothstep( 0.52f, 1.0f, uLife ) ) * ParentFade;
				if ( AuxFade < 0.015f )
				{
					Out.WorldSpacePos = vec3( 0.0f );
					Out.Normal = Hc; Out.Tangent = vec3( 0.0f ); Out.Bitangent = vec3( 0.0f ); Out.UV2 = vec2( 0.0f );
					Out.Position = float4( 0.0f, 0.0f, -2.0f, 1.0f );
					return Out;
				}

				float3 ParticleWorld = mul( WorldMatrix, float4( AuxP, 1.0f ) ).xyz;
				float3 VelWorld = mul( CastTo3x3( WorldMatrix ), AuxVel );
				float3 Forward, Right, Up;
				MaliangBillboardBasis( ParticleWorld, Forward, Right, Up );

				float2 Vel2D = float2( dot( VelWorld, Right ), dot( VelWorld, Up ) );
				float VelLen = length( Vel2D );
				float2 AxisA = ( VelLen > 0.001f ) ? ( Vel2D / VelLen ) : float2( 0.0f, 1.0f );
				float2 AxisB = float2( -AxisA.y, AxisA.x );

				float Stretch = 1.0f + saturate( VelLen * 0.032f ) * 1.45f * ( 1.0f - uLife * 0.65f );
				float HalfSize = max( BaseUV1.y, 0.6f ) * lerp( 1.15f, 0.34f, uLife ) * BurstScale * AvgScale * ML_CFG_GLOBAL_SCALE;
				float2 FinalC = ( AxisA * ( Corner.x * Stretch ) + AxisB * ( Corner.y * 0.68f ) ) * HalfSize;
				float3 FinalWorld = ParticleWorld + Right * FinalC.x + Up * FinalC.y;

				Out.WorldSpacePos = FinalWorld;
				Out.Normal = Hc;
				Out.Tangent = AuxP;
				Out.Bitangent = float3( Corner.x, Corner.y, 0.0f );
				Out.UV2 = float2( AuxFade, uLife );
				Out.Position = FixProjectionAndMul( ViewProjectionMatrix, float4( FinalWorld, 1.0f ) );
				return Out;
			}
		]]
	}

	MainCode VS_maliang_trail
	{
		Input = "VS_INPUT_PDXMESHSTANDARD"
		Output = "VS_OUTPUT_MALIANG"
		Code
		[[
			PDX_MAIN
			{
				VS_OUTPUT_MALIANG Out;
				#ifdef PDX_MESH_UV1
					float2 UV1In = Input.UV1;
				#else
					float2 UV1In = float2( 1.0f, 1.5f );
				#endif
				Out.UV0 = Input.UV0;
				Out.UV1 = UV1In;
				Out.InstanceIndex = Input.InstanceIndices.y;

				float T = MaliangTime();
				float2 Corner; float3 CenterPos; float2 BaseUV1;
				MaliangDecodeQuad( Input.Position.xyz, Input.Normal.xyz, UV1In, Corner, CenterPos, BaseUV1 );
				float4x4 WorldMatrix = PdxMeshGetWorldMatrix( Input.InstanceIndices.y );
				float AvgScale = MaliangAvgScale( WorldMatrix );

				float TrailLen = ML_CFG_TRAIL_LENGTH;
				if ( TrailLen < 0.01f )
				{
					Out.WorldSpacePos = vec3( 0.0f );
					Out.Normal = vec3( 0.0f ); Out.Tangent = vec3( 0.0f ); Out.Bitangent = vec3( 0.0f ); Out.UV2 = vec2( 0.0f );
					Out.Position = float4( 0.0f, 0.0f, -2.0f, 1.0f );
					return Out;
				}

				float SegIdx = max( floor( BaseUV1.x + 0.0001f ), 1.0f );
				float3 LagP;
				float3 H;
				float SegFrac;
				float TrailFade;

				#ifdef MALIANG_TRAIL_BOUNCE
					SegFrac = saturate( SegIdx / 5.0f );
					float T_lag = T - SegFrac * TrailLen * 1.45f;
					float HitCur, FadeCur, FirstCur, LocCur;
					MaliangPlexusTrajectoryEx( CenterPos, T, 1.0f, HitCur, FadeCur, FirstCur, LocCur );
					float HitLag, FadeLag, FirstLag, LocLag;
					LagP = MaliangPlexusTrajectoryEx( CenterPos, T_lag, 1.0f, HitLag, FadeLag, FirstLag, LocLag );
					float3 HashKey = floor( CenterPos + 0.5f );
					H = MaliangHash3( HashKey, frac( dot( HashKey, float3( 0.013f, 0.017f, 0.023f ) ) ), 1.0f );
					float ValidCycle = ( LocLag < LocCur ) ? 1.0f : 0.0f;
					TrailFade = ValidCycle * min( FadeCur, FadeLag ) * MaliangSafePow( 1.0f - SegFrac * 0.82f, 1.35f );
				#else
					SegFrac = saturate( SegIdx / 4.0f );
					float T_lag = T - SegFrac * TrailLen * 1.65f;
					float Phase = saturate( ( BaseUV1.x - SegIdx ) / 0.98f );
					float3 HashKey = floor( CenterPos * 4.0f + 0.5f ) * 0.25f;
					H = MaliangHash3( HashKey, Phase, 0.0f );
					float SeedAngle = H.x * 6.2831853f;
					float Wt = T_lag * ( 0.52f + 0.34f * H.z ) * ML_CFG_SPARK_SPEED * ML_CFG_GLOBAL_SPEED;
					float SwayAmp = 12.5f;
					float RiseHeight = 24.0f;
					float3 CurlF = MaliangBeltramiCurl3D( CenterPos * 0.55f + H * 18.0f, Wt * 0.85f ) * ( SwayAmp * 0.85f * ML_CFG_GLOBAL_TURBULENCE );
					float3 DartF = MaliangErraticDart( T_lag, H );
					float3 DriftLocal = CurlF + DartF + float3(
						sin( Wt * 1.12f + SeedAngle ) * SwayAmp + cos( Wt * 0.63f + H.y * 19.0f ) * ( SwayAmp * 0.45f ),
						sin( Wt * 0.86f + H.y * 23.0f ) * ( RiseHeight * 0.42f ),
						cos( Wt * 0.94f + H.z * 17.0f ) * ( SwayAmp * 0.72f )
					);
					float ShieldGT;
					LagP = MaliangApplyShieldDeflect( CenterPos + DriftLocal, 0.0f, ShieldGT );
					float BlinkFreq = ( 1.25f + 1.35f * H.y ) * ML_CFG_SPARK_SPEED * ML_CFG_GLOBAL_SPEED;
					float BlinkWave = 0.5f + 0.5f * sin( T * BlinkFreq + H.x * 47.0f + Phase * 19.0f );
					float BlinkPow = BlinkWave * BlinkWave;
					float Blink = 0.14f + 0.86f * ( BlinkPow * BlinkPow * BlinkWave );
					float bsT = max( ML_CFG_BODY_SCALE, 0.25f );
					float InFrontT = ( 1.0f - smoothstep( -26.0f * bsT, -4.0f * bsT, LagP.z ) ) * ( 1.0f - smoothstep( 12.0f * bsT, 28.0f * bsT, abs( LagP.x ) ) ) * smoothstep( 124.0f * bsT, 144.0f * bsT, LagP.y ) * ( 1.0f - smoothstep( 168.0f * bsT, 186.0f * bsT, LagP.y ) );
					TrailFade = Blink * ( 1.0f - ML_CFG_FACE_AVOID_STRENGTH * InFrontT ) * MaliangSafePow( 1.0f - SegFrac * 0.82f, 1.45f );
				#endif

				if ( TrailFade < 0.015f )
				{
					Out.WorldSpacePos = vec3( 0.0f );
					Out.Normal = H; Out.Tangent = vec3( 0.0f ); Out.Bitangent = vec3( 0.0f ); Out.UV2 = vec2( 0.0f );
					Out.Position = float4( 0.0f, 0.0f, -2.0f, 1.0f );
					return Out;
				}

				float3 ParticleWorld = mul( WorldMatrix, float4( LagP, 1.0f ) ).xyz;
				float3 Forward, Right, Up;
				MaliangBillboardBasis( ParticleWorld, Forward, Right, Up );
				float HalfSize = max( BaseUV1.y, 0.4f ) * lerp( 0.88f, 0.28f, SegFrac ) * AvgScale * ML_CFG_GLOBAL_SCALE * ML_CFG_SPARK_SCALE;
				float3 FinalWorld = ParticleWorld + Right * ( Corner.x * HalfSize ) + Up * ( Corner.y * HalfSize );

				Out.WorldSpacePos = FinalWorld;
				Out.Normal = H;
				Out.Tangent = LagP;
				Out.Bitangent = float3( Corner.x, Corner.y, 0.0f );
				Out.UV2 = float2( saturate( TrailFade ), SegFrac );
				Out.Position = FixProjectionAndMul( ViewProjectionMatrix, float4( FinalWorld, 1.0f ) );
				return Out;
			}
		]]
	}
}

PixelShader =
{
	Code
	[[
		float3 MaliangPlexusThemeCol( float Seed, float Variant )
		{
			#ifdef MALIANG_PLEXUS_PRISM
				float3 C1 = float3( 0.16f, 0.78f, 1.00f );
				float3 C2 = float3( 0.74f, 0.36f, 1.00f );
				float3 C3 = float3( 1.00f, 0.76f, 0.24f );
				float f = frac( Seed * 1.73f + Variant * 0.37f );
				return ( f < 0.5f ) ? lerp( C1, C2, f * 2.0f ) : lerp( C2, C3, ( f - 0.5f ) * 2.0f );
			#elif defined( MALIANG_PLEXUS_BOUNCE )
				float3 Jade = float3( 0.20f, 0.92f, 0.78f );
				float3 Gold = float3( 1.00f, 0.76f, 0.20f );
				float3 Azure = float3( 0.26f, 0.66f, 1.00f );
				float f = frac( Seed * 2.13f + Variant * 0.29f );
				return ( f < 0.5f ) ? lerp( Jade, Gold, f * 2.0f ) : lerp( Gold, Azure, ( f - 0.5f ) * 2.0f );
			#else
				float3 IceBlue = float3( 0.14f, 0.68f, 1.00f );
				float3 CyanGlow = float3( 0.38f, 0.90f, 1.00f );
				float3 StarGold = float3( 1.00f, 0.84f, 0.36f );
				float3 Base = lerp( IceBlue, CyanGlow, frac( Seed * 2.71f ) );
				return lerp( Base, StarGold, step( 0.76f, frac( Seed * 3.17f ) ) * 0.78f );
			#endif
		}
	]]

	MainCode PS_maliang_plexus_nodes
	{
		Input = "VS_OUTPUT_MALIANG"
		Output = "PS_MALIANG_OUT"
		Code
		[[
			PDX_MAIN
			{
				float2 P = Input.Bitangent.xy;
				float clipR = 0.98f - dot( P, P );
				float T = MaliangTime();
				float3 H = Input.Normal;
				float HitFlash = Input.Tangent.x;
				float NodeAttr = Input.Tangent.y;

				int PrimMode = ML_CFG_PRIMITIVE_MODE;
				if ( PrimMode == 0 )
				{
					#ifdef MALIANG_PLEXUS_PRISM
						PrimMode = ( H.z < 0.56f ) ? 2 : 1;
					#elif defined( MALIANG_PLEXUS_BOUNCE )
						PrimMode = ( H.z < 0.72f ) ? 1 : 2;
					#else
						PrimMode = ( H.z < 0.28f ) ? 1 : 4;
					#endif
				}

				float3 BaseCol = MaliangPlexusThemeCol( H.x, NodeAttr );
				float ShapeA;
				float3 ShapeRGB;
				MaliangRenderPrimitive( PrimMode, P, Input.UV0, BaseCol, H, T, HitFlash, DiffuseMap, ShapeA, ShapeRGB );
				clip( clipR );

				float Alpha = saturate( ShapeA * Input.UV2.x * ML_CFG_SPARK_OPACITY * ML_CFG_GLOBAL_OPACITY );
				Alpha = MaliangApplyOpacity( Alpha, Input.Position.xy, Input.InstanceIndex );
				clip( Alpha - 0.008f );

				float3 FinalRGB = MaliangToneGuard( ShapeRGB * Input.UV2.y * 1.38f * ML_CFG_GLOBAL_GLOW, 0.84f, 2.05f, 0.04f );
				return MaliangPackOutput( float4( FinalRGB, Alpha ), vec4( 0.0f ) );
			}
		]]
	}

	MainCode PS_maliang_plexus_edges
	{
		Input = "VS_OUTPUT_MALIANG"
		Output = "PS_MALIANG_OUT"
		Code
		[[
			PDX_MAIN
			{
				float T = MaliangTime() * ML_CFG_GLOBAL_SPEED;
				float u = Input.UV0.x;
				float dv = abs( Input.UV0.y - 0.5f ) * 2.0f;
				clip( 0.98f - dv );

				float Seed = Input.Normal.x;
				float Prox = Input.Normal.y;
				float Flash = Input.Normal.z;

				float EndFade = smoothstep( 0.0f, 0.06f, u ) * ( 1.0f - smoothstep( 0.94f, 1.0f, u ) );
				float Core = exp( -dv * dv * 22.0f );
				float Aura = exp( -dv * dv * 2.6f ) * 0.54f * ( 1.0f - smoothstep( 0.14f, 0.98f, dv ) );

				float PulsePos = frac( T * 0.42f + Seed * 1.37f );
				float dp = abs( u - PulsePos );
				float Pulse = exp( -dp * dp * 34.0f );

				float Energy = saturate( ( Core * ( 0.86f + 0.65f * Pulse ) + Aura * ( 0.74f + 0.48f * Pulse ) ) * EndFade );
				float Alpha = saturate( Energy * Input.UV2.x * ( 0.72f + 0.28f * Prox ) * ML_CFG_GLOBAL_OPACITY );
				Alpha = MaliangApplyOpacity( Alpha, Input.Position.xy, Input.InstanceIndex );
				clip( Alpha - 0.008f );

				float3 LineCol = MaliangPlexusThemeCol( Seed, u );
				float3 BrightCol = lerp( LineCol, float3( 1.00f, 0.96f, 0.84f ), saturate( Core * 0.32f + Pulse * 0.42f + Flash * 0.35f ) );
				float3 FinalRGB = MaliangToneGuard( BrightCol * ( 1.28f + 0.48f * Pulse + 0.45f * Prox ) * ML_CFG_GLOBAL_GLOW, 0.80f, 1.92f, 0.03f );
				return MaliangPackOutput( float4( FinalRGB, Alpha ), vec4( 0.0f ) );
			}
		]]
	}

	MainCode PS_maliang_plexus_facets
	{
		Input = "VS_OUTPUT_MALIANG"
		Output = "PS_MALIANG_OUT"
		Code
		[[
			PDX_MAIN
			{
				float T = MaliangTime() * ML_CFG_GLOBAL_SPEED;
				float3 Bary = Input.Bitangent;
				float3 dB = max( abs( ddx_fine( Bary ) ) + abs( ddy_fine( Bary ) ), vec3( 1e-4f ) );
				float3 a3 = smoothstep( vec3( 0.0f ), dB * 1.8f, Bary );
				float Wire = 1.0f - min( a3.x, min( a3.y, a3.z ) );

				float3 N = MaliangSafeNormalize( Input.Normal, float3( 0.0f, 1.0f, 0.0f ) );
				float3 V = MaliangSafeNormalize( CameraPosition - Input.WorldSpacePos, float3( 0.0f, 0.0f, -1.0f ) );
				if ( dot( N, V ) < 0.0f ) { N = -N; }
				float NdotV = saturate( dot( N, V ) );
				float Fres = MaliangSafePow( saturate( 1.0f - NdotV ), 1.85f );

				float Prox = Input.UV2.y;
				float Shimmer = 0.78f + 0.28f * sin( T * 1.9f + dot( Input.Tangent, float3( 0.07f, 0.05f, 0.09f ) ) );
				float FillA = ( 0.34f + 0.56f * Fres ) * ML_CFG_PLEXUS_FACET_ALPHA;
				float EdgeA = Wire * ( 0.42f + 0.40f * Prox );
				float Alpha = saturate( ( FillA + EdgeA ) * Input.UV2.x * Shimmer * ML_CFG_GLOBAL_OPACITY );
				Alpha = MaliangApplyOpacity( Alpha, Input.Position.xy, Input.InstanceIndex );
				clip( Alpha - 0.008f );

				float SeedF = frac( dot( floor( Input.Tangent * 0.2f ), float3( 0.13f, 0.29f, 0.41f ) ) );
				float3 BaseCol = MaliangPlexusThemeCol( SeedF, Prox );
				float3 Prism = MaliangPrismRimFast( NdotV, BaseCol, 0.48f );
				float3 FacetCol = lerp( BaseCol * ( 0.85f + 0.55f * Fres ) + Prism, lerp( BaseCol, float3( 1.00f, 0.96f, 0.86f ), 0.42f ) * 1.35f, Wire );
				float3 FinalRGB = MaliangToneGuard( FacetCol * ( 1.12f + 0.32f * Prox ) * ML_CFG_GLOBAL_GLOW, 0.78f, 1.75f, 0.02f );
				return MaliangPackOutput( float4( FinalRGB, Alpha ), vec4( 0.0f ) );
			}
		]]
	}

	MainCode PS_maliang_aux_burst
	{
		Input = "VS_OUTPUT_MALIANG"
		Output = "PS_MALIANG_OUT"
		Code
		[[
			PDX_MAIN
			{
				float2 P = Input.Bitangent.xy;
				float R2 = dot( P, P );
				clip( 0.96f - R2 );
				float R = sqrt( R2 );
				float uLife = Input.UV2.y;

				float Core = exp( -R2 * 11.0f );
				float Streak = exp( -P.y * P.y * 6.5f - P.x * P.x * 1.8f ) * 0.68f;
				float Alpha = saturate( ( Core * 1.15f + Streak ) * ( 1.0f - smoothstep( 0.16f, 0.96f, R ) ) * Input.UV2.x * ML_CFG_SPARK_OPACITY * ML_CFG_GLOBAL_OPACITY );
				Alpha = MaliangApplyOpacity( Alpha, Input.Position.xy, Input.InstanceIndex );
				clip( Alpha - 0.008f );

				float3 C0 = float3( 1.00f, 0.94f, 0.56f );
				float3 C1 = float3( 0.24f, 0.94f, 0.78f );
				float3 C2 = float3( 0.26f, 0.56f, 1.00f );
				float3 Col = MaliangColorOverLife( saturate( uLife * ML_CFG_COLOR_LIFE_SHIFT ), C0, C1, C2 );
				float3 FinalRGB = MaliangToneGuard( Col * ( 1.48f + 0.65f * Core ) * ML_CFG_GLOBAL_GLOW, 0.82f, 2.02f, 0.03f );
				return MaliangPackOutput( float4( FinalRGB, Alpha ), vec4( 0.0f ) );
			}
		]]
	}

	MainCode PS_maliang_trail
	{
		Input = "VS_OUTPUT_MALIANG"
		Output = "PS_MALIANG_OUT"
		Code
		[[
			PDX_MAIN
			{
				float2 P = Input.Bitangent.xy;
				float R2 = dot( P, P );
				clip( 0.96f - R2 );
				float R = sqrt( R2 );
				float SegFrac = Input.UV2.y;

				float Core = exp( -R2 * 8.0f );
				float Halo = exp( -R2 * 2.2f ) * 0.58f;
				float Alpha = saturate( ( Core + Halo ) * ( 1.0f - smoothstep( 0.18f, 0.96f, R ) ) * Input.UV2.x * 0.78f * ML_CFG_SPARK_OPACITY * ML_CFG_GLOBAL_OPACITY );
				Alpha = MaliangApplyOpacity( Alpha, Input.Position.xy, Input.InstanceIndex );
				clip( Alpha - 0.008f );

				#ifdef MALIANG_TRAIL_BOUNCE
					float3 C0 = float3( 1.00f, 0.84f, 0.30f );
					float3 C1 = float3( 0.20f, 0.92f, 0.78f );
					float3 C2 = float3( 0.26f, 0.54f, 1.00f );
				#else
					float3 C0 = float3( 0.98f, 0.98f, 0.42f );
					float3 C1 = float3( 0.44f, 0.88f, 0.28f );
					float3 C2 = float3( 0.18f, 0.64f, 0.34f );
				#endif
				float3 Col = MaliangColorOverLife( saturate( SegFrac * ML_CFG_COLOR_LIFE_SHIFT ), C0, C1, C2 );
				float3 FinalRGB = MaliangToneGuard( Col * ( 1.24f + 0.42f * Core ) * ML_CFG_GLOBAL_GLOW, 0.80f, 1.82f, 0.03f );
				return MaliangPackOutput( float4( FinalRGB, Alpha ), vec4( 0.0f ) );
			}
		]]
	}
}
