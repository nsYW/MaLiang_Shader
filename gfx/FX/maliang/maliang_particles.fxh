VertexShader =
{
	MainCode VS_maliang_billboard
	{
		Input = "VS_INPUT_PDXMESHSTANDARD"
		Output = "VS_OUTPUT_MALIANG"
		Code
		[[
			PDX_MAIN
			{
				VS_OUTPUT_MALIANG Out;
				Out.Tangent = float3( 1.0f, 0.0f, 0.0f );
				Out.Bitangent = float3( 0.0f, 1.0f, 0.0f );
				Out.InstanceIndex = Input.InstanceIndices.y;
				float T = MaliangTime();

				#ifdef MALIANG_EYE_SPARK
					VS_OUTPUT_PDXMESH Sk = PdxMeshVertexShaderStandard( Input );
					Out.UV0 = Sk.UV0;
					Out.UV1 = Sk.UV1;

					float2 Corner = Input.Normal.xy * 1.41421356f;
					float2 BaseUV1 = Sk.UV1 - Corner * 0.0004f;
					float Phase = BaseUV1.x;
					float HalfSize = max( abs( BaseUV1.y ), 0.05f );
					float Side = ( BaseUV1.y >= 0.0f ) ? 1.0f : -1.0f;

					float PhaseQ = floor( Phase * 64.0f + 0.37f ) * 0.015625f;
					float3 H = MaliangHash3( float3( PhaseQ * 10.0f, 1.0f, 2.0f ), PhaseQ, Side );
					float SpeedVar = 0.72f + 0.56f * H.y;
					float Life = frac( T * 0.54f * SpeedVar + Phase );
					float Grow = smoothstep( 0.0f, 0.16f, Life );
					float Fade = 1.0f - smoothstep( 0.58f, 1.0f, Life );
					float Twinkle = 0.72f + 0.28f * sin( T * ( 5.2f * SpeedVar ) + Phase * 37.0f );
					float OpacityAnim = saturate( Grow * Fade * Twinkle );
					if ( OpacityAnim < 0.018f )
					{
						Out.WorldSpacePos = vec3( 0.0f ); Out.Normal = H; Out.UV2 = vec2( 0.0f );
						Out.Position = float4( 0.0f, 0.0f, -2.0f, 1.0f );
						return Out;
					}
					float SizeAnim = HalfSize * ( 0.35f + 0.92f * Grow * ( 1.0f - 0.55f * Life ) );
					float3 PivotWorld = Sk.WorldSpacePos;
					float3 Forward, Right, Up;
					MaliangBillboardBasis( PivotWorld, Forward, Right, Up );

					float Sway = sin( T * ( 2.4f * SpeedVar ) + H.x * 18.0f ) * 1.25f;
					float3 ParticleWorld = PivotWorld
						+ Right * ( Side * ( 6.4f * ( 0.08f + Life * 0.92f ) ) + Sway * 0.35f )
						+ float3( 0.0f, Life * 8.8f + cos( T * 2.1f + H.y * 14.0f ) * 0.65f, 0.0f )
						+ Forward * ( 0.95f + Life * 1.45f );

					float SpinDir = ( H.y > 0.5f ) ? 1.0f : -1.0f;
					float Ang = H.x * 6.2831853f + T * 1.65f * SpinDir * ( 0.6f + 0.8f * H.z );
					float Sa, Ca;
					sincos( Ang, Sa, Ca );
					float2 RotC = float2( Corner.x * Ca - Corner.y * Sa, Corner.x * Sa + Corner.y * Ca ) * SizeAnim;

					float3 FinalWorld = ParticleWorld + Right * RotC.x + Up * RotC.y;
					Out.WorldSpacePos = FinalWorld;
					Out.Bitangent = float3( Corner.x, Corner.y, 0.0f );
					Out.Normal = H;
					Out.UV2 = float2( OpacityAnim, Life );
					Out.Position = FixProjectionAndMul( ViewProjectionMatrix, float4( FinalWorld, 1.0f ) );
				#elif defined( MALIANG_FIRE_PLUME )
					#ifdef PDX_MESH_UV1
						float2 UV1In = Input.UV1;
					#else
						float2 UV1In = float2( 0.0f, 0.5f );
					#endif
					Out.UV0 = Input.UV0;
					Out.UV1 = UV1In;

					float2 Corner; float3 CenterPos; float2 BaseUV1;
					MaliangDecodeQuad( Input.Position.xyz, Input.Normal.xyz, UV1In, Corner, CenterPos, BaseUV1 );
					float4x4 WorldMatrix = PdxMeshGetWorldMatrix( Input.InstanceIndices.y );
					float AvgScale = MaliangAvgScale( WorldMatrix );

					float LayerIdx = floor( BaseUV1.x + 0.0001f );
					float Layer = saturate( LayerIdx * 0.5f );
					float Phase = saturate( max( 0.0f, BaseUV1.x - LayerIdx ) / 0.98f );
					float BaseSize = max( BaseUV1.y, 0.1f ) * AvgScale;
					float3 HashKey = floor( CenterPos * 4.0f + 0.5f ) * 0.25f;
					float3 H = MaliangHash3( HashKey, Phase, LayerIdx );
					float SpeedVar = ( 0.78f + 0.54f * H.y ) * ML_CFG_FLAME_SPEED * ML_CFG_GLOBAL_SPEED;

					#ifdef MALIANG_BODY_FIRE
						float Life = frac( T * ( 0.44f + 0.22f * Layer ) * SpeedVar + Phase );
						float RiseH = 44.0f + 22.0f * Layer;
						float CurlAmp = ( 5.5f + 13.5f * Life ) * ( 0.75f + 0.55f * Layer ) * ML_CFG_GLOBAL_TURBULENCE;
						float WindK = ML_CFG_PHYS_WIND_X * 0.55f;
						float TaperXZ = 1.0f;
					#elif defined( MALIANG_TORCH_FIRE )
						float Life = frac( T * ( 0.96f + 0.46f * Layer ) * SpeedVar + Phase );
						float RiseH = 22.0f + 9.5f * Layer;
						float CurlAmp = ( 1.4f + 4.8f * Life ) * ( 0.72f + 0.55f * Layer ) * ML_CFG_GLOBAL_TURBULENCE;
						float WindK = ML_CFG_PHYS_WIND_X * 0.22f;
						float TaperXZ = lerp( 1.0f, 0.28f, pow( Life, 0.78f ) );
					#else
						float Life = frac( T * ( 0.86f + 0.42f * Layer ) * SpeedVar + Phase );
						float RiseH = 14.5f + 6.5f * Layer;
						float CurlAmp = ( 1.1f + 3.6f * Life ) * ( 0.70f + 0.55f * Layer ) * ML_CFG_GLOBAL_TURBULENCE;
						float WindK = ML_CFG_PHYS_WIND_X * 0.16f;
						float TaperXZ = lerp( 1.0f, 0.30f, pow( Life, 0.78f ) );
					#endif

					float Birth = smoothstep( 0.0f, 0.12f, Life );
					float Fade  = 1.0f - smoothstep( 0.58f, 1.0f, Life );
					float OpacityAnim = saturate( Birth * Fade );
					if ( OpacityAnim < 0.018f )
					{
						Out.WorldSpacePos = vec3( 0.0f ); Out.Normal = float3( H.x, H.y, Layer ); Out.UV2 = vec2( 0.0f );
						Out.Position = float4( 0.0f, 0.0f, -2.0f, 1.0f );
						return Out;
					}

					float3 CurlF1 = MaliangBeltramiCurl3D( CenterPos * 0.65f + H * 18.0f + float3( 0.0f, -Life * 8.0f, 0.0f ), T * 1.45f * SpeedVar );
					float3 LP = CenterPos;
					LP.xz *= TaperXZ;
					LP.x += CurlF1.x * CurlAmp + WindK * pow( Life, 1.25f );
					LP.z += CurlF1.z * ( CurlAmp * 0.78f );
					LP.y += pow( Life, 0.82f ) * RiseH + CurlF1.y * ( CurlAmp * 0.35f );
					float3 VelLocal = float3( CurlF1.x * CurlAmp * 1.4f + WindK, RiseH * 1.15f + CurlF1.y * CurlAmp * 0.5f, CurlF1.z * CurlAmp * 1.1f );

					#ifdef MALIANG_BODY_FIRE
						float ShieldGFB;
						LP = MaliangApplyShieldDeflect( LP, 0.0f, ShieldGFB );
						float3 ParticleWorld = mul( WorldMatrix, float4( LP, 1.0f ) ).xyz;
						float3 VelWorld = mul( CastTo3x3( WorldMatrix ), VelLocal );
					#elif defined( MALIANG_TORCH_FIRE )
						float3 TorchWorld = mul( WorldMatrix, float4( 0.0f, 0.0f, 0.0f, 1.0f ) ).xyz;
						float3 CamToTorch = CameraPosition - TorchWorld;
						float3 CamFwdT = normalize( float3( CamToTorch.x, 0.0f, CamToTorch.z ) + float3( 0.0f, 0.0f, -0.0001f ) );
						float3 WorldUpT = float3( 0.0f, 1.0f, 0.0f );
						float3 CamRightT = normalize( cross( WorldUpT, CamFwdT ) );
						float3 ParticleWorld = TorchWorld + ( CamRightT * LP.x + WorldUpT * LP.y + CamFwdT * LP.z ) * AvgScale;
						float3 VelWorld = CamRightT * VelLocal.x + WorldUpT * VelLocal.y + CamFwdT * VelLocal.z;
					#else
						float3 HoverOrigin, CamRightH, WorldUpH, CamFwdH;
						MaliangHandFrame( WorldMatrix, HoverOrigin, CamRightH, WorldUpH, CamFwdH, AvgScale );
						float3 ParticleWorld = HoverOrigin + ( CamRightH * LP.x + WorldUpH * LP.y + CamFwdH * LP.z ) * AvgScale;
						float3 VelWorld = CamRightH * VelLocal.x + WorldUpH * VelLocal.y + CamFwdH * VelLocal.z;
					#endif

					float3 Forward, Right, Up;
					MaliangBillboardBasis( ParticleWorld, Forward, Right, Up );
					float2 Vel2D = float2( dot( VelWorld, Right ), dot( VelWorld, Up ) );
					float VelLen = length( Vel2D );
					float2 AxisY = ( VelLen > 0.001f ) ? ( Vel2D / VelLen ) : float2( 0.0f, 1.0f );
					float2 AxisX = float2( AxisY.y, -AxisY.x );

					float IsSpark = step( 0.75f, Layer );
					float IsSmokeWisp = step( 0.25f, Layer ) * ( 1.0f - IsSpark );
					float SizeGrow = lerp( lerp( 0.55f, 1.38f, pow( Life, 0.55f ) ), lerp( 1.05f, 0.36f, Life ), IsSpark );
					float SizeAnim = BaseSize * SizeGrow * lerp( 1.0f, 1.45f, IsSmokeWisp * smoothstep( 0.35f, 0.90f, Life ) );
					float StretchY = lerp( lerp( 1.55f, 1.15f, smoothstep( 0.45f, 0.95f, Life ) ), 2.45f, IsSpark );
					float StretchX = lerp( lerp( 0.72f, 1.05f, smoothstep( 0.45f, 0.95f, Life ) ), 0.38f, IsSpark );
					float2 FinalC = ( AxisX * ( Corner.x * StretchX ) + AxisY * ( Corner.y * StretchY ) ) * SizeAnim;

					float3 FinalWorld = ParticleWorld + Right * FinalC.x + Up * FinalC.y;
					Out.WorldSpacePos = FinalWorld;
					Out.Tangent = LP;
					Out.Bitangent = float3( Corner.x, Corner.y, 0.0f );
					Out.Normal = float3( H.x, H.y, Layer );
					Out.UV2 = float2( OpacityAnim, Life );
					Out.Position = FixProjectionAndMul( ViewProjectionMatrix, float4( FinalWorld, 1.0f ) );
				#else
					#ifdef PDX_MESH_UV1
						float2 UV1In = Input.UV1;
					#else
						float2 UV1In = float2( 0.0f, 0.5f );
					#endif
					Out.UV0 = Input.UV0;
					Out.UV1 = UV1In;

					float2 Corner; float3 CenterPos; float2 BaseUV1;
					MaliangDecodeQuad( Input.Position.xyz, Input.Normal.xyz, UV1In, Corner, CenterPos, BaseUV1 );
					float4x4 WorldMatrix = PdxMeshGetWorldMatrix( Input.InstanceIndices.y );
					float AvgScale = MaliangAvgScale( WorldMatrix );

					#if defined( MALIANG_RISE_H )
						float RiseHeight = MALIANG_RISE_H;
					#else
						float RiseHeight = 30.0f;
					#endif
					#if defined( MALIANG_RISE_SPD )
						float RiseSpeed = MALIANG_RISE_SPD;
					#else
						float RiseSpeed = 0.20f;
					#endif
					#if defined( MALIANG_FLOW_X )
						float FlowX = MALIANG_FLOW_X;
					#else
						float FlowX = 0.0f;
					#endif
					#if defined( MALIANG_SWAY_AMP )
						float SwayAmp = MALIANG_SWAY_AMP;
					#else
						float SwayAmp = 6.2f;
					#endif
					#if defined( MALIANG_SPIN_SPD )
						float SpinSpeed = MALIANG_SPIN_SPD;
					#else
						float SpinSpeed = 0.80f;
					#endif
					#if defined( MALIANG_ORBIT_RAD )
						float OrbitRad = MALIANG_ORBIT_RAD;
					#else
						float OrbitRad = 0.0f;
					#endif

					float Phase = saturate( BaseUV1.x );
					float HalfSize = max( BaseUV1.y, 0.05f ) * AvgScale * ML_CFG_GLOBAL_SCALE;
					float3 HashKey = floor( CenterPos * 4.0f + 0.5f ) * 0.25f;
					float3 H = MaliangHash3( HashKey, Phase, 0.0f );

					float SeedAngle = H.x * 6.2831853f;
					#ifdef MALIANG_MIST_EXPAND
						float SpeedVar = ( 0.72f + 0.58f * H.y ) * ML_CFG_MIST_SPEED * ML_CFG_GLOBAL_SPEED;
						HalfSize *= ML_CFG_MIST_SCALE;
					#else
						float SpeedVar = ( 0.72f + 0.58f * H.y ) * ML_CFG_SPARK_SPEED * ML_CFG_GLOBAL_SPEED;
						HalfSize *= ML_CFG_SPARK_SCALE;
					#endif
					float SpinDir = ( H.y > 0.5f ) ? 1.0f : -1.0f;
					float SpinMult = ( 0.55f + 1.05f * H.z ) * ML_CFG_GLOBAL_SPIN;
					float Life = frac( T * RiseSpeed * SpeedVar + Phase );

					#ifdef MALIANG_FIREFLY_MOTION
						float BlinkFreq = ( 1.25f + 1.35f * H.y ) * ML_CFG_SPARK_SPEED * ML_CFG_GLOBAL_SPEED;
						float BlinkWave = 0.5f + 0.5f * sin( T * BlinkFreq + H.x * 47.0f + Phase * 19.0f );
						float BlinkPow = BlinkWave * BlinkWave;
						float Blink = 0.14f + 0.86f * ( BlinkPow * BlinkPow * BlinkWave );
						float OpacityAnim = saturate( Blink );
						float SizeAnim = HalfSize * ( 0.72f + 0.48f * Blink );
					#elif defined( MALIANG_MIST_EXPAND )
						float OpacityAnim = smoothstep( 0.0f, 0.24f, Life ) * ( 1.0f - smoothstep( 0.56f, 1.0f, Life ) );
						float Breathe = 0.92f + 0.14f * sin( T * ( 0.9f + 0.8f * H.z ) + H.x * 12.0f );
						#ifdef MALIANG_RADIAL_EXPAND
							float SizeAnim = HalfSize * lerp( 0.52f, 1.72f, pow( Life, 0.72f ) ) * Breathe;
						#else
							float SizeAnim = HalfSize * lerp( 0.56f, 1.32f, pow( Life, 0.72f ) ) * Breathe;
						#endif
					#else
						float Grow = smoothstep( 0.0f, 0.20f, Life );
						float Shrink = 1.0f - smoothstep( 0.68f, 1.0f, Life ) * 0.78f;
						float Breathe = 0.78f + 0.36f * sin( T * ( 2.2f + 2.6f * H.z ) + H.x * 28.0f );
						float Twinkle = 0.64f + 0.36f * sin( T * ( 3.8f * SpeedVar ) + Phase * 37.0f );
						float OpacityAnim = saturate( sin( Life * 3.14159265f ) * Twinkle );
						float SizeAnim = HalfSize * ( 0.18f + 1.08f * Grow * Shrink ) * Breathe;
					#endif

					if ( OpacityAnim < 0.018f )
					{
						Out.WorldSpacePos = vec3( 0.0f ); Out.Normal = H; Out.UV2 = vec2( 0.0f );
						Out.Position = float4( 0.0f, 0.0f, -2.0f, 1.0f );
						return Out;
					}

					#ifdef MALIANG_HAND_UP
						float3 HoverOrigin, CamRightH, WorldUpH, CamFwdH;
						MaliangHandFrame( WorldMatrix, HoverOrigin, CamRightH, WorldUpH, CamFwdH, AvgScale );
						float3 PivotWorld = HoverOrigin + ( CamRightH * CenterPos.x + WorldUpH * CenterPos.y + CamFwdH * CenterPos.z ) * AvgScale;
					#else
						float3 PivotWorld = mul( WorldMatrix, float4( CenterPos, 1.0f ) ).xyz;
					#endif

					float3 LocalP = CenterPos;
					#ifdef MALIANG_FIREFLY_MOTION
						float Wt = T * ( 0.52f + 0.34f * H.z ) * ML_CFG_SPARK_SPEED * ML_CFG_GLOBAL_SPEED;
						float3 CurlF = MaliangBeltramiCurl3D( CenterPos * 0.55f + H * 18.0f, Wt * 0.85f ) * ( SwayAmp * 0.85f * ML_CFG_GLOBAL_TURBULENCE );
						float3 DartF = MaliangErraticDart( T, H );
						float3 DriftLocal = CurlF + DartF + float3(
							sin( Wt * 1.12f + SeedAngle ) * SwayAmp + cos( Wt * 0.63f + H.y * 19.0f ) * ( SwayAmp * 0.45f ),
							sin( Wt * 0.86f + H.y * 23.0f ) * ( RiseHeight * 0.42f ),
							cos( Wt * 0.94f + H.z * 17.0f ) * ( SwayAmp * 0.72f )
						);
						float ShieldGF;
						LocalP = MaliangApplyShieldDeflect( CenterPos + DriftLocal, 0.0f, ShieldGF );
						SizeAnim *= ( 1.0f + 0.22f * ShieldGF );
						float InFrontF = ( 1.0f - smoothstep( -26.0f, -4.0f, LocalP.z ) ) * ( 1.0f - smoothstep( 12.0f, 28.0f, abs( LocalP.x ) ) ) * smoothstep( 124.0f, 144.0f, LocalP.y ) * ( 1.0f - smoothstep( 168.0f, 186.0f, LocalP.y ) );
						OpacityAnim *= ( 1.0f - ML_CFG_FACE_AVOID_STRENGTH * InFrontF );
						float3 Drift = mul( CastTo3x3( WorldMatrix ), LocalP - CenterPos );
					#elif defined( MALIANG_RADIAL_EXPAND )
						#if defined( MALIANG_EXPAND_DIST )
							float ExpandDist = MALIANG_EXPAND_DIST;
						#else
							float ExpandDist = 82.0f;
						#endif
						float3 FromCore = CenterPos - float3( 0.0f, -54.0f, 4.0f );
						float3 RadDir = normalize( FromCore + float3( 0.001f, 0.001f, 0.001f ) );
						float3 RadWorld = normalize( mul( CastTo3x3( WorldMatrix ), RadDir ) );
						float sR, cR;
						sincos( T * ( 1.4f * SpeedVar ) + SeedAngle, sR, cR );
						float3 DriftLocal = RadDir * ( Life * ExpandDist ) + float3( sR * SwayAmp, Life * RiseHeight * 0.45f, cR * ( SwayAmp * 0.6f ) );
						LocalP = CenterPos + DriftLocal;
						float3 Drift = RadWorld * ( Life * ExpandDist * AvgScale ) + float3(
							sR * SwayAmp,
							Life * RiseHeight * 0.45f,
							cR * ( SwayAmp * 0.6f )
						) * AvgScale;
					#else
						float SwirlPhase = T * ( 1.15f * SpeedVar ) + SeedAngle + Life * 2.4f;
						float sSw, cSw, sOrb, cOrb;
						sincos( SwirlPhase, sSw, cSw );
						sincos( T * 1.85f + SeedAngle, sOrb, cOrb );
						float3 CamFwdM, CamRightM, CamUpM;
						MaliangBillboardBasis( PivotWorld, CamFwdM, CamRightM, CamUpM );
						float3 CurlFlow = MaliangBeltramiCurl3D( CenterPos + H * 22.0f, T * SpeedVar ) * ( SwayAmp * 0.62f * pow( Life, 0.85f ) * ML_CFG_MIST_TURB * ML_CFG_GLOBAL_TURBULENCE );
						float3 DriftLocal = CurlFlow + float3(
							( Life - 0.45f ) * FlowX + sSw * ( SwayAmp * 0.64f ) + cOrb * OrbitRad,
							( Life - 0.22f ) * RiseHeight,
							cSw * ( SwayAmp * 0.48f ) + sOrb * OrbitRad
						);
						LocalP = CenterPos + DriftLocal;
						float3 Drift = CamRightM * ( ( Life - 0.45f ) * FlowX * AvgScale ) + ( CurlFlow + float3(
							sSw * ( SwayAmp * 0.64f ) + cOrb * OrbitRad,
							( Life - 0.22f ) * RiseHeight,
							cSw * ( SwayAmp * 0.48f ) + sOrb * OrbitRad
						) ) * AvgScale;
						#if !defined( MALIANG_HAND_UP ) && !defined( MALIANG_MIST_EXPAND )
							float IsHeadSpE = step( CenterPos.y, -4.0f );
							float ShieldGE;
							float3 DeflP = MaliangApplyShieldDeflect( LocalP, IsHeadSpE, ShieldGE );
							Drift += mul( CastTo3x3( WorldMatrix ), DeflP - LocalP );
							LocalP = DeflP;
							SizeAnim *= ( 1.0f + 0.14f * ShieldGE );
						#endif
					#endif

					float3 ParticleWorld = PivotWorld + Drift;
					float3 Forward, Right, Up;
					MaliangBillboardBasis( ParticleWorld, Forward, Right, Up );

					#if defined( MALIANG_MIST_EXPAND ) && !defined( MALIANG_RADIAL_EXPAND )
						float3 MeshAxisX = MaliangSafeNormalize( float3( GetMatrixData( WorldMatrix, 0, 0 ), GetMatrixData( WorldMatrix, 1, 0 ), GetMatrixData( WorldMatrix, 2, 0 ) ), float3( 1.0f, 0.0f, 0.0f ) );
						float SideStack = smoothstep( 0.42f, 0.90f, abs( dot( MeshAxisX, Forward ) ) );
						OpacityAnim *= lerp( 1.0f, 0.42f, SideStack );
						SizeAnim *= lerp( 1.0f, 0.78f, SideStack );
					#endif

					#ifdef MALIANG_FIREFLY_MOTION
						float Ang = 0.0f;
					#else
						float Ang = SeedAngle + T * SpinSpeed * SpinDir * SpinMult;
					#endif
					float Sa, Ca;
					sincos( Ang, Sa, Ca );
					float2 RotC = float2( Corner.x * Ca - Corner.y * Sa, Corner.x * Sa + Corner.y * Ca ) * SizeAnim;
					#if !defined( MALIANG_MIST_EXPAND ) && !defined( MALIANG_FIREFLY_MOTION )
						RotC.y *= 1.08f;
					#endif

					float3 BillOffW = Right * RotC.x + Up * RotC.y;
					float3 FinalWorld = ParticleWorld + BillOffW;
					float3 WCol0 = float3( GetMatrixData( WorldMatrix, 0, 0 ), GetMatrixData( WorldMatrix, 1, 0 ), GetMatrixData( WorldMatrix, 2, 0 ) );
					float3 WCol1 = float3( GetMatrixData( WorldMatrix, 0, 1 ), GetMatrixData( WorldMatrix, 1, 1 ), GetMatrixData( WorldMatrix, 2, 1 ) );
					float3 WCol2 = float3( GetMatrixData( WorldMatrix, 0, 2 ), GetMatrixData( WorldMatrix, 1, 2 ), GetMatrixData( WorldMatrix, 2, 2 ) );
					float InvScale2 = 1.0f / max( AvgScale * AvgScale, 1e-4f );
					float3 BillOffL = float3( dot( WCol0, BillOffW ), dot( WCol1, BillOffW ), dot( WCol2, BillOffW ) ) * InvScale2;
					Out.WorldSpacePos = FinalWorld;
					Out.Tangent = LocalP + BillOffL;
					Out.Bitangent = float3( Corner.x, Corner.y, 0.0f );
					#ifdef MALIANG_FIREFLY_MOTION
						Out.UV2 = float2( saturate( OpacityAnim ), Blink );
					#else
						Out.UV2 = float2( saturate( OpacityAnim ), Life );
					#endif
					Out.Normal = H;
					Out.Position = FixProjectionAndMul( ViewProjectionMatrix, float4( FinalWorld, 1.0f ) );
				#endif
				return Out;
			}
		]]
	}

	MainCode VS_maliang_orbit_quad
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
					float2 UV1In = float2( 0.0f, 0.5f );
				#endif
				Out.UV0 = Input.UV0;
				Out.UV1 = UV1In;
				Out.Tangent = float3( 1.0f, 0.0f, 0.0f );
				Out.Bitangent = float3( 0.0f, 1.0f, 0.0f );
				Out.InstanceIndex = Input.InstanceIndices.y;

				float T = MaliangTime();
				float2 Corner; float3 CenterPos; float2 BaseUV1;
				MaliangDecodeQuad( Input.Position.xyz, Input.Normal.xyz, UV1In, Corner, CenterPos, BaseUV1 );
				float4x4 WorldMatrix = PdxMeshGetWorldMatrix( Input.InstanceIndices.y );
				float AvgScale = MaliangAvgScale( WorldMatrix );
				float3 HashKey = floor( CenterPos * 4.0f + 0.5f ) * 0.25f;

				#ifdef MALIANG_VS_COMET
					#ifdef MALIANG_HAND_UP
						float BaseSpeed = 2.85f * ML_CFG_COMET_SPEED * ML_CFG_GLOBAL_SPEED; float TiltAmp = 1.85f; float BobAmp = 0.95f;
						float EmitRate = 1.25f * ML_CFG_COMET_SPEED * ML_CFG_GLOBAL_SPEED; float WakeSpread = 1.65f; float CurlAmp = 2.10f * ML_CFG_GLOBAL_TURBULENCE;
						float BuoyAmp = 2.80f; float VelScale = 0.090f;
					#else
						float BaseSpeed = 1.98f * ML_CFG_COMET_SPEED * ML_CFG_GLOBAL_SPEED; float TiltAmp = 15.5f; float BobAmp = 3.80f;
						float EmitRate = 0.74f * ML_CFG_COMET_SPEED * ML_CFG_GLOBAL_SPEED; float WakeSpread = 6.80f; float CurlAmp = 10.2f * ML_CFG_GLOBAL_TURBULENCE;
						float BuoyAmp = 12.0f; float VelScale = 0.034f;
					#endif
					float OrbitIdx = floor( BaseUV1.x + 0.0001f );
					float Cid = frac( OrbitIdx * 0.193f + 0.07f );
					float ParticlePhase = saturate( max( 0.0f, BaseUV1.x - OrbitIdx ) / 0.98f );
					float BaseSize = max( BaseUV1.y, 0.1f );
					float IsHead = ( ParticlePhase < 0.012f ) ? 1.0f : 0.0f;
					float R_orb = max( length( CenterPos.xz ), 1.2f );
					float Y_orb = CenterPos.y;

					float3 RotP;
					float3 VelLocal;
					float TailT;
					float LifeFade;
					float Seed1;
					float Twinkle;
					float SizeAnim;
					float IsOuter = 0.0f;

					if ( IsHead > 0.5f )
					{
						MaliangCometEmitterWithVel( OrbitIdx, R_orb, Y_orb, T, BaseSpeed, TiltAmp, BobAmp, RotP, VelLocal );
						TailT = 0.0f;
						Seed1 = Cid;
						Twinkle = 0.92f + 0.22f * sin( T * 6.8f + OrbitIdx * 2.3f );
						LifeFade = 1.0f;
						SizeAnim = BaseSize * AvgScale * ( 1.08f + 0.16f * sin( T * 5.8f + OrbitIdx * 2.3f ) );
					}
					else
					{
						float RawPhase = T * EmitRate + ParticlePhase;
						float Epoch = floor( RawPhase );
						float Life = frac( RawPhase );
						float t_birth = ( Epoch - ParticlePhase ) / max( EmitRate, 1e-4f );

						float3 H = MaliangHash3( float3( Epoch, OrbitIdx * 13.7f, floor( ParticlePhase * 64.0f + 0.37f ) ), ParticlePhase, OrbitIdx );
						Seed1 = H.x;
						IsOuter = step( 0.46f, H.z );

						float BirthIn = smoothstep( 0.0f, 0.045f, Life );
						float InvL = 1.0f - Life;
						float DieOut = InvL * sqrt( InvL );
						Twinkle = 0.52f + 0.48f * sin( T * ( 8.8f + 9.4f * H.x ) + H.y * 41.0f );
						LifeFade = saturate( BirthIn * DieOut * lerp( 0.85f + 0.35f * Twinkle, 0.58f + 0.62f * Twinkle, IsOuter ) );
						if ( LifeFade < 0.015f )
						{
							Out.WorldSpacePos = vec3( 0.0f ); Out.Normal = float3( Seed1, Cid, Twinkle ); Out.UV2 = vec2( 0.0f );
							Out.Position = float4( 0.0f, 0.0f, -2.0f, 1.0f );
							return Out;
						}

						float3 SpawnPos, SpawnVel;
						MaliangCometEmitterWithVel( OrbitIdx, R_orb, Y_orb, t_birth, BaseSpeed, TiltAmp, BobAmp, SpawnPos, SpawnVel );

						float3 CurlVec = MaliangBeltramiCurl3D( SpawnPos + H * 24.0f, T );
						float3 ScatterDir = normalize( ( H - 0.5f ) + float3( 0.001f, 0.001f, 0.001f ) );
						float LifeS = Life * sqrt( Life );
						float ExpDecay = exp( -Life * 2.8f );
						float3 Scatter = ScatterDir * ( WakeSpread * lerp( 0.22f, 1.48f, IsOuter ) * Life );
						float3 Inertia = SpawnVel * ( 0.036f * ( 1.0f - ExpDecay ) );
						float3 Turb    = CurlVec * ( CurlAmp * lerp( 0.24f, 1.52f, IsOuter ) * LifeS );
						float3 Buoy    = float3( 0.0f, BuoyAmp * lerp( 0.20f, 1.38f, IsOuter ) * LifeS, 0.0f );

						RotP = SpawnPos + Inertia + Scatter + Turb + Buoy;
						VelLocal = SpawnVel * ExpDecay + CurlVec * ( CurlAmp * 1.2f ) + float3( 0.0f, BuoyAmp * 0.8f, 0.0f );
						TailT = max( 0.05f, Life );
						SizeAnim = BaseSize * AvgScale * lerp( 1.22f, 0.22f, sqrt( Life ) ) * lerp( 1.0f, 0.72f + 0.42f * Twinkle, IsOuter ) * ( 0.42f + 0.58f * BirthIn );
					}

					#ifdef MALIANG_HAND_UP
						float3 HoverOrigin, CamRightH, WorldUpH, CamFwdH;
						MaliangHandFrame( WorldMatrix, HoverOrigin, CamRightH, WorldUpH, CamFwdH, AvgScale );
						float3 ParticleWorld = HoverOrigin + ( CamRightH * RotP.x + WorldUpH * RotP.y + CamFwdH * RotP.z ) * AvgScale;
						float3 VelWorld = CamRightH * VelLocal.x + WorldUpH * VelLocal.y + CamFwdH * VelLocal.z;
					#else
						float3 ParticleWorld = mul( WorldMatrix, float4( RotP, 1.0f ) ).xyz;
						float3 VelWorld = mul( CastTo3x3( WorldMatrix ), VelLocal );
					#endif

					float3 Forward, Right, Up;
					MaliangBillboardBasis( ParticleWorld, Forward, Right, Up );

					float2 Vel2D = float2( dot( VelWorld, Right ), dot( VelWorld, Up ) );
					float Vel2DLen = length( Vel2D );
					float2 AxisA = ( Vel2DLen > 0.001f ) ? ( Vel2D / Vel2DLen ) : float2( 1.0f, 0.0f );
					float2 AxisB = float2( -AxisA.y, AxisA.x );

					float HeadWakeStreak = ( IsHead > 0.5f ) ? 0.0f : ( ( 1.0f - smoothstep( 0.16f, lerp( 0.76f, 0.48f, IsOuter ), TailT ) ) * saturate( Vel2DLen * VelScale ) * ML_CFG_COMET_TAIL_STRETCH );
					float StretchAlong = lerp( 1.0f, lerp( 2.85f, 2.05f, IsOuter ), HeadWakeStreak );
					float StretchPerp  = lerp( 1.0f, lerp( 0.42f, 0.56f, IsOuter ), HeadWakeStreak );

					float SpinDir = ( Seed1 > 0.5f ) ? 1.0f : -1.0f;
					float SpinAng = ( IsHead > 0.5f ) ? ( T * 1.65f * SpinDir ) : ( ( Seed1 * 6.2831853f + T * 3.2f * SpinDir ) * ( 1.0f - HeadWakeStreak ) );
					float Ss, Cs;
					sincos( SpinAng, Ss, Cs );
					float2 RCorner = float2( Corner.x * Cs - Corner.y * Ss, Corner.x * Ss + Corner.y * Cs );
					float2 FinalC = ( AxisA * ( RCorner.x * StretchAlong ) + AxisB * ( RCorner.y * StretchPerp ) ) * SizeAnim;

					float3 FinalWorld = ParticleWorld + Right * FinalC.x + Up * FinalC.y;
					Out.WorldSpacePos = FinalWorld;
					Out.Normal = float3( Seed1, Cid, Twinkle );
					Out.UV2 = float2( LifeFade, TailT );
					Out.Position = FixProjectionAndMul( ViewProjectionMatrix, float4( FinalWorld, 1.0f ) );
				#else
					float RingIdx = floor( BaseUV1.x + 0.0001f );
					float Phase = saturate( max( 0.0f, BaseUV1.x - RingIdx ) / 0.98f );
					float HalfSize = max( BaseUV1.y, 0.2f ) * AvgScale;
					float Dir = ( frac( RingIdx * 0.5f ) < 0.25f ) ? 1.0f : -1.0f;
					float3 H = MaliangHash3( HashKey, Phase, RingIdx );

					#ifdef MALIANG_HAND_UP
						float OrbitSpd = ( 0.95f + 0.28f * frac( RingIdx * 0.37f ) ) * Dir;
						float BobAmp = 1.25f; float BobSpd = 2.25f;
					#else
						float OrbitSpd = ( 0.32f + 0.12f * frac( RingIdx * 0.37f ) ) * Dir;
						float BobAmp = 3.8f; float BobSpd = 1.45f;
					#endif

					float Sa, Ca;
					sincos( T * OrbitSpd, Sa, Ca );
					float3 LP = CenterPos;
					LP.y += sin( T * BobSpd + Phase * 6.2831853f + RingIdx * 1.7f ) * BobAmp;
					float3 RotP = MaliangRotY( LP, Ca, Sa );

					float FaceClear = 1.0f;
					#ifdef MALIANG_HAND_UP
						float3 HoverOrigin, CamRightH, WorldUpH, CamFwdH;
						MaliangHandFrame( WorldMatrix, HoverOrigin, CamRightH, WorldUpH, CamFwdH, AvgScale );
						float3 ParticleWorld = HoverOrigin + ( CamRightH * RotP.x + WorldUpH * RotP.y + CamFwdH * RotP.z ) * AvgScale;
					#else
						float3 ParticleWorld = mul( WorldMatrix, float4( RotP, 1.0f ) ).xyz;
						float InFront = 1.0f - smoothstep( -28.0f, -4.0f, RotP.z );
						float NearFaceX = 1.0f - smoothstep( 16.0f, 34.0f, abs( RotP.x ) );
						float NearFaceY = smoothstep( 116.0f, 138.0f, RotP.y ) * ( 1.0f - smoothstep( 170.0f, 190.0f, RotP.y ) );
						FaceClear = 1.0f - 0.78f * InFront * NearFaceX * NearFaceY;
					#endif

					float3 Forward, Right, Up;
					MaliangBillboardBasis( ParticleWorld, Forward, Right, Up );

					float Pulse = 0.60f + 0.40f * sin( T * ( 2.05f + 0.95f * H.y ) + Phase * 12.566f );
					float ScaleAnim = HalfSize * ( 0.88f + 0.22f * Pulse );
					float St, Ct;
					sincos( sin( T * 1.15f + H.x * 12.0f ) * 0.085f, St, Ct );
					float2 RotC = float2( Corner.x * Ct - Corner.y * St, Corner.x * St + Corner.y * Ct ) * ScaleAnim;

					float3 FinalWorld = ParticleWorld + Right * RotC.x + Up * RotC.y;
					Out.WorldSpacePos = FinalWorld;
					Out.Bitangent = float3( Corner.x, Corner.y, 0.0f );
					Out.Normal = float3( H.x, H.y, FaceClear );
					Out.UV2 = float2( saturate( ( 0.48f + 0.52f * Pulse ) * FaceClear ), Pulse );
					Out.Position = FixProjectionAndMul( ViewProjectionMatrix, float4( FinalWorld, 1.0f ) );
				#endif
				return Out;
			}
		]]
	}

	MainCode VS_maliang_vortex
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
					float2 UV1In = float2( 0.0f, 0.5f );
				#endif
				Out.UV0 = Input.UV0;
				Out.UV1 = UV1In;
				Out.Tangent = float3( 1.0f, 0.0f, 0.0f );
				Out.Bitangent = float3( 0.0f, 1.0f, 0.0f );
				Out.InstanceIndex = Input.InstanceIndices.y;

				float T = MaliangTime();
				float2 Corner; float3 CenterPos; float2 BaseUV1;
				MaliangDecodeQuad( Input.Position.xyz, Input.Normal.xyz, UV1In, Corner, CenterPos, BaseUV1 );
				float4x4 WorldMatrix = PdxMeshGetWorldMatrix( Input.InstanceIndices.y );
				float AvgScale = MaliangAvgScale( WorldMatrix );

				float ArmIdx = floor( BaseUV1.x + 0.0001f );
				float Phase = saturate( max( 0.0f, BaseUV1.x - ArmIdx ) / 0.98f );
				float BaseSize = max( BaseUV1.y, 0.2f ) * AvgScale * ML_CFG_GLOBAL_SCALE;
				float3 HashKey = float3( ArmIdx * 7.3f, floor( Phase * 64.0f + 0.37f ), floor( CenterPos.z + 0.5f ) );
				float3 H = MaliangHash3( HashKey, Phase, ArmIdx );
				float SpeedVar = ( 0.80f + 0.42f * H.y ) * ML_CFG_GLOBAL_SPEED;
				float VortexScale = ML_CFG_GLOBAL_VORTEX;
				float TurbScale = ML_CFG_VORTEX_TURB_AMP * ML_CFG_GLOBAL_TURBULENCE;

				float DirSign = 1.0f;

				float3 RotP;
				float3 VelLocal;
				float Life;
				float Fade;
				float SizeAnim;

				#ifdef MALIANG_VORTEX_BATCH
					float IsConverge = step( 0.5f, Input.Tangent.x );
					if ( IsConverge > 0.5f )
					{
						Life = frac( T * ML_CFG_VORTEX_CONVERGE_SPEED * SpeedVar + Phase );
						Fade = MaliangEvalAlphaCurve( Life, ML_CFG_VORTEX_FADE_IN, ML_CFG_VORTEX_FADE_OUT );
						float DragK = exp( -Life * ML_CFG_VORTEX_DRAG );
						float BaseAng = MaliangSafeAtan2( CenterPos.z, CenterPos.x );
						float R_base = max( length( CenterPos.xz ), 54.0f );
						float uUp = smoothstep( 0.25f, 0.68f, Life );
						float R_in = lerp( R_base, 36.0f, pow( saturate( Life / 0.60f ), 0.85f ) * saturate( ML_CFG_VORTEX_RADIAL_PULL ) );
						float R_up = lerp( 36.0f, 36.0f + 20.0f * ML_CFG_VORTEX_RADIAL_PULL, saturate( ( Life - 0.40f ) / 0.60f ) );
						float R_cur = lerp( R_in, R_up, uUp );
						float Y_cur = 10.0f + H.z * 14.0f + 162.0f * ML_CFG_VORTEX_BUOYANCY * pow( Life, 1.75f );
						float AngVel = ( 2.05f + 2.15f * ( 46.0f / max( R_cur, 32.0f ) ) ) * SpeedVar * VortexScale * DragK;
						float Theta = BaseAng + DirSign * ( T * 1.72f * SpeedVar * VortexScale + pow( Life, 0.85f ) * 9.8f * VortexScale );
						float sTh, cTh;
						sincos( Theta, sTh, cTh );
						float3 CurlC = MaliangBeltramiCurl3D( float3( cTh * R_cur, Y_cur, sTh * R_cur ) * ML_CFG_VORTEX_TURB_FREQ + H * 16.0f, T * 0.90f * SpeedVar ) * ( TurbScale * ( 0.65f + 0.90f * uUp ) );
						RotP = float3( cTh * R_cur, Y_cur, sTh * R_cur ) + CurlC;
						float R_safeC = max( length( RotP.xz ), 35.0f );
						RotP.xz = ( RotP.xz / max( length( RotP.xz ), 0.001f ) ) * R_safeC;
						float dR_c = lerp( -44.0f, 18.0f, uUp ) * ML_CFG_VORTEX_RADIAL_PULL;
						float dY_c = lerp( 26.0f, 140.0f, uUp ) * ML_CFG_VORTEX_BUOYANCY;
						VelLocal = float3( -sTh * R_cur * AngVel * DirSign + cTh * dR_c, dY_c, cTh * R_cur * AngVel * DirSign + sTh * dR_c ) + CurlC * 1.8f;
						float InFrontFace = ( 1.0f - smoothstep( -26.0f, -10.0f, RotP.z ) ) * ( 1.0f - smoothstep( 14.0f, 28.0f, abs( RotP.x ) ) ) * smoothstep( 128.0f, 144.0f, RotP.y ) * ( 1.0f - smoothstep( 170.0f, 186.0f, RotP.y ) );
						float FrontSoftC = 1.0f - 0.42f * ( 1.0f - smoothstep( -28.0f, -4.0f, RotP.z ) );
						Fade *= ( 1.0f - ML_CFG_FACE_AVOID_STRENGTH * InFrontFace ) * FrontSoftC;
					}
					else
					{
						#ifdef MALIANG_VORTEX_TORNADO
							Life = frac( T * ML_CFG_VORTEX_TORNADO_SPEED * SpeedVar + Phase );
							Fade = MaliangEvalAlphaCurve( Life, ML_CFG_VORTEX_FADE_IN, ML_CFG_VORTEX_FADE_OUT );
							float DragK = exp( -Life * ML_CFG_VORTEX_DRAG );
							float BaseAng = MaliangSafeAtan2( CenterPos.z, CenterPos.x );
							float R_base = max( length( CenterPos.xz ), 35.0f );
							float R_top = R_base * ( 1.0f + 0.48f * ML_CFG_VORTEX_RADIAL_PULL ) + 14.0f * ML_CFG_VORTEX_RADIAL_PULL;
							float R_cur = lerp( R_base, R_top, Life * Life ) + sin( Life * 9.424778f + ArmIdx * 1.57f ) * 3.6f;
							float dR_dt = ( R_top - R_base ) * 2.0f * Life * ML_CFG_VORTEX_TORNADO_SPEED * SpeedVar;
							float Y_cur = lerp( 6.0f, 6.0f + 172.0f * ML_CFG_VORTEX_BUOYANCY, pow( Life, 0.92f ) ) + ( H.z - 0.5f ) * 10.0f;
							float AngVel = ( 2.25f + 1.05f * ( 42.0f / max( R_cur, 28.0f ) ) ) * SpeedVar * VortexScale * DragK;
							float Theta = BaseAng + DirSign * ( T * 1.75f * SpeedVar * VortexScale + Life * ( 8.4f + 1.4f * H.x ) * VortexScale );
							float sTh, cTh;
							sincos( Theta, sTh, cTh );
							float3 CurlE = MaliangBeltramiCurl3D( float3( cTh * R_cur, Y_cur, sTh * R_cur ) * ML_CFG_VORTEX_TURB_FREQ + H * 14.0f, T * 0.95f * SpeedVar ) * ( TurbScale * ( 0.78f + 0.96f * Life ) );
							RotP = float3( cTh * R_cur, Y_cur, sTh * R_cur ) + CurlE;
							float R_safe = max( length( RotP.xz ), 35.0f );
							RotP.xz = ( RotP.xz / max( length( RotP.xz ), 0.001f ) ) * R_safe;
							VelLocal = float3( -sTh * R_cur * AngVel * DirSign + cTh * dR_dt, 54.0f * SpeedVar * ML_CFG_VORTEX_BUOYANCY, cTh * R_cur * AngVel * DirSign + sTh * dR_dt ) + CurlE * 2.0f;
							float InFrontFace = ( 1.0f - smoothstep( -26.0f, -10.0f, RotP.z ) ) * ( 1.0f - smoothstep( 14.0f, 28.0f, abs( RotP.x ) ) ) * smoothstep( 128.0f, 144.0f, RotP.y ) * ( 1.0f - smoothstep( 170.0f, 186.0f, RotP.y ) );
							float FrontSoftT = 1.0f - 0.42f * ( 1.0f - smoothstep( -28.0f, -4.0f, RotP.z ) );
							Fade *= ( 1.0f - ML_CFG_FACE_AVOID_STRENGTH * InFrontFace ) * FrontSoftT;
						#else
							float VortexCY = 112.0f;
							float VortexCZ = 30.0f;
							Life = frac( T * ML_CFG_VORTEX_GALAXY_SPEED * SpeedVar + Phase );
							Fade = MaliangEvalAlphaCurve( Life, ML_CFG_VORTEX_FADE_IN, ML_CFG_VORTEX_FADE_OUT );
							float DragK = exp( -Life * ML_CFG_VORTEX_DRAG );
							float2 RelXY = CenterPos.xy - float2( 0.0f, VortexCY );
							float BaseAng = MaliangSafeAtan2( RelXY.y, RelXY.x );
							float R_max = max( length( RelXY ), 20.0f );
							float R_min = 9.0f + 5.5f * H.z;
							float R_cur = lerp( R_max, R_min, pow( Life, 0.86f ) * saturate( ML_CFG_VORTEX_RADIAL_PULL ) );
							float LogTwist = ML_CFG_VORTEX_SWIRL_TWIST * VortexScale * log( ( R_max + 8.0f ) / ( R_cur + 8.0f ) );
							float Theta = BaseAng + DirSign * ( T * 1.10f * SpeedVar * VortexScale + LogTwist );
							float sTh, cTh;
							sincos( Theta, sTh, cTh );
							float DepthBowl = ML_CFG_VORTEX_FUNNEL_DEPTH * pow( saturate( 1.0f - R_cur / max( R_max, 24.0f ) ), 1.35f );
							float3 BaseP = float3( cTh * R_cur, VortexCY + sTh * R_cur, VortexCZ + DepthBowl + ( H.x - 0.5f ) * 5.0f );
							float3 CurlG = MaliangBeltramiCurl3D( BaseP * ML_CFG_VORTEX_TURB_FREQ + H * 18.0f, T * 0.85f * SpeedVar ) * ( TurbScale * ( 0.62f + 1.05f * ( R_cur / max( R_max, 24.0f ) ) ) );
							RotP = BaseP + float3( CurlG.x, CurlG.y, abs( CurlG.z ) * 0.45f );
							RotP.z = max( RotP.z, VortexCZ - 1.5f );
							float TanSpd = ( 1.10f + ML_CFG_VORTEX_KEPLER_SHEAR * ( R_max / ( R_cur + 8.0f ) ) ) * R_cur * VortexScale * DragK;
							float RadSpd = -( R_max - R_min ) * ML_CFG_VORTEX_GALAXY_SPEED * ML_CFG_VORTEX_RADIAL_PULL;
							VelLocal = float3( -sTh * TanSpd * DirSign + cTh * RadSpd, cTh * TanSpd * DirSign + sTh * RadSpd, 10.0f ) + CurlG * 2.2f;
						#endif
					}
				#else
					#if defined( MALIANG_VORTEX_CY )
						float VortexCY = MALIANG_VORTEX_CY;
					#else
						float VortexCY = 114.0f;
					#endif
					float VortexCZ = 30.0f;
					Life = frac( T * ML_CFG_VORTEX_GALAXY_SPEED * SpeedVar + Phase );
					Fade = MaliangEvalAlphaCurve( Life, ML_CFG_VORTEX_FADE_IN, ML_CFG_VORTEX_FADE_OUT );
					float DragK = exp( -Life * ML_CFG_VORTEX_DRAG );
					float2 RelXY = CenterPos.xy - float2( 0.0f, VortexCY );
					float BaseAng = MaliangSafeAtan2( RelXY.y, RelXY.x );
					float R_max = max( length( RelXY ), 20.0f );
					float R_min = 9.0f + 5.5f * H.z;
					float R_cur = lerp( R_max, R_min, pow( Life, 0.86f ) * saturate( ML_CFG_VORTEX_RADIAL_PULL ) );
					float LogTwist = ML_CFG_VORTEX_SWIRL_TWIST * VortexScale * log( ( R_max + 8.0f ) / ( R_cur + 8.0f ) );
					float Theta = BaseAng + DirSign * ( T * 1.10f * SpeedVar * VortexScale + LogTwist );
					float sTh, cTh;
					sincos( Theta, sTh, cTh );
					float DepthBowl = ML_CFG_VORTEX_FUNNEL_DEPTH * pow( saturate( 1.0f - R_cur / max( R_max, 24.0f ) ), 1.35f );
					float3 BaseP = float3( cTh * R_cur, VortexCY + sTh * R_cur, VortexCZ + DepthBowl + ( H.x - 0.5f ) * 5.0f );
					float3 CurlG = MaliangBeltramiCurl3D( BaseP * ML_CFG_VORTEX_TURB_FREQ + H * 18.0f, T * 0.85f * SpeedVar ) * ( TurbScale * ( 0.62f + 1.05f * ( R_cur / max( R_max, 24.0f ) ) ) );
					RotP = BaseP + float3( CurlG.x, CurlG.y, abs( CurlG.z ) * 0.45f );
					RotP.z = max( RotP.z, VortexCZ - 1.5f );
					float TanSpd = ( 1.10f + ML_CFG_VORTEX_KEPLER_SHEAR * ( R_max / ( R_cur + 8.0f ) ) ) * R_cur * VortexScale * DragK;
					float RadSpd = -( R_max - R_min ) * ML_CFG_VORTEX_GALAXY_SPEED * ML_CFG_VORTEX_RADIAL_PULL;
					VelLocal = float3( -sTh * TanSpd * DirSign + cTh * RadSpd, cTh * TanSpd * DirSign + sTh * RadSpd, 10.0f ) + CurlG * 2.2f;
				#endif

				Fade *= MaliangSoftBodyFade( RotP, 0.0f, ML_CFG_SDF_SOFTNESS );
				if ( Fade < 0.015f )
				{
					Out.WorldSpacePos = vec3( 0.0f );
					Out.Normal = float3( H.x, ArmIdx, H.z );
					Out.UV2 = vec2( 0.0f );
					Out.Position = float4( 0.0f, 0.0f, -2.0f, 1.0f );
					return Out;
				}

				float Breathe = 1.0f + ML_CFG_VORTEX_BREATHE_AMP * sin( T * ( 2.6f + 1.8f * H.y ) + H.x * 19.0f );
				SizeAnim = BaseSize * MaliangEvalSizeCurve( Life, ML_CFG_VORTEX_SIZE_START, ML_CFG_VORTEX_SIZE_PEAK, ML_CFG_VORTEX_SIZE_END ) * Breathe;

				float3 ParticleWorld = mul( WorldMatrix, float4( RotP, 1.0f ) ).xyz;
				float3 VelWorld = mul( CastTo3x3( WorldMatrix ), VelLocal );
				float3 Forward, Right, Up;
				MaliangBillboardBasis( ParticleWorld, Forward, Right, Up );

				int ShapeMode = ML_CFG_VORTEX_SHAPE_MODE;
				float UseStretch = 0.0f;
				float SizeShapeMul = 1.0f;
				if ( ShapeMode == 0 )
				{
					if ( H.z < 0.56f )
					{
						SizeShapeMul = 0.88f;
						UseStretch = 0.0f;
					}
					else if ( H.z < 0.86f )
					{
						SizeShapeMul = 1.48f;
						UseStretch = 0.0f;
					}
					else
					{
						SizeShapeMul = 0.78f;
						UseStretch = 1.0f;
					}
				}
				else if ( ShapeMode == 1 )
				{
					SizeShapeMul = 0.96f;
					UseStretch = 0.0f;
				}
				else if ( ShapeMode == 2 )
				{
					SizeShapeMul = 1.60f;
					UseStretch = 0.0f;
				}
				else if ( ShapeMode == 3 )
				{
					SizeShapeMul = 1.25f;
					UseStretch = 0.0f;
				}
				else
				{
					SizeShapeMul = 0.82f;
					UseStretch = 1.0f;
				}

				float2 FinalC;
				if ( UseStretch > 0.5f )
				{
					float2 Vel2D = float2( dot( VelWorld, Right ), dot( VelWorld, Up ) );
					float Vel2DLen = length( Vel2D );
					float2 AxisA = ( Vel2DLen > 0.001f ) ? ( Vel2D / Vel2DLen ) : float2( 1.0f, 0.0f );
					float2 AxisB = float2( -AxisA.y, AxisA.x );
					float StreakAmt = saturate( Vel2DLen * 0.010f ) * saturate( ML_CFG_VORTEX_STRETCH );
					float StretchAlong = 1.0f + StreakAmt * 1.95f;
					float StretchPerp  = lerp( 0.92f, 0.56f, StreakAmt );
					FinalC = ( AxisA * ( Corner.x * StretchAlong ) + AxisB * ( Corner.y * StretchPerp ) ) * ( SizeAnim * SizeShapeMul );
				}
				else
				{
					float SpinDirV = ( H.y > 0.5f ) ? 1.0f : -1.0f;
					float SpinAngV = H.x * 6.2831853f + SpinDirV * T * ML_CFG_VORTEX_SPIN_SPEED * ML_CFG_GLOBAL_SPIN * ( 0.65f + 0.70f * H.z );
					float sV, cV;
					sincos( SpinAngV, sV, cV );
					FinalC = float2( Corner.x * cV - Corner.y * sV, Corner.x * sV + Corner.y * cV ) * ( SizeAnim * SizeShapeMul );
				}
				Out.Normal = float3( H.x, ArmIdx, H.z );
				float3 FinalWorld = ParticleWorld + Right * FinalC.x + Up * FinalC.y;

				Out.WorldSpacePos = FinalWorld;
				Out.Tangent = RotP;
				Out.UV2 = float2( saturate( Fade ), Life );
				Out.Position = FixProjectionAndMul( ViewProjectionMatrix, float4( FinalWorld, 1.0f ) );
				return Out;
			}
		]]
	}
}

PixelShader =
{
	MainCode PS_maliang_vol_puff
	{
		Input = "VS_OUTPUT_MALIANG"
		Output = "PS_MALIANG_OUT"
		Code
		[[
			PDX_MAIN
			{
				float T = MaliangTime();

				#ifdef MALIANG_FIRE_PLUME
					float2 P = Input.Bitangent.xy;
					float R2 = dot( P, P );
					clip( 0.96f - R2 );
					float R = sqrt( R2 );

					float Seed1 = Input.Normal.x;
					float Seed2 = Input.Normal.y;
					float Layer = Input.Normal.z;
					float LifeFade = Input.UV2.x;
					float Life = Input.UV2.y;

					float IsSpark = step( 0.75f, Layer );
					float IsSmokeLayer = step( 0.25f, Layer ) * ( 1.0f - IsSpark );

					if ( IsSpark > 0.5f )
					{
						float SparkCore = exp( -P.x * P.x * 16.0f - P.y * P.y * 3.2f );
						float SparkGlow = exp( -R2 * 3.8f ) * 0.45f;
						float SparkVis = saturate( ( SparkCore * 1.25f + SparkGlow ) * ( 1.0f - smoothstep( 0.14f, 0.96f, R ) ) * LifeFade * ML_CFG_GLOBAL_OPACITY );
						clip( SparkVis - 0.010f );
						float3 EmberCol = MaliangSampleBlackbody( lerp( 1500.0f, 3600.0f, saturate( 1.0f - Life * 0.75f ) ) );
						float3 EmissiveS = MaliangToneGuard( EmberCol * float3( 1.95f, 1.35f, 0.58f ) * ML_CFG_FLAME_INTENSITY * ML_CFG_GLOBAL_GLOW, 0.92f, 2.35f, 0.02f ) * SparkVis;
						float DithS = MaliangApplyOpacity( 1.0f, Input.Position.xy, Input.InstanceIndex );
						return MaliangPackOutput( float4( EmissiveS * DithS, SparkVis * 0.18f * DithS ), float4( 1.0f, 1.0f, 1.0f, saturate( SparkVis * 8.0f ) ) );
					}

					float yNorm = saturate( P.y * 0.5f + 0.5f );
					float PinchX = lerp( 0.88f, 0.30f, pow( yNorm, 1.15f ) );
					float2 TongueP = float2( P.x / max( PinchX, 0.18f ), P.y );
					float TR2 = dot( TongueP, TongueP );
					float TongueMask = exp( -TR2 * 2.15f ) * ( 1.0f - smoothstep( 0.18f, 0.96f, R ) );

					float3 vP = float3( Input.UV0 * 1.15f + float2( Seed1, Seed2 - T * 1.35f * ML_CFG_FLAME_SPEED ), T * 1.45f + Seed1 * 8.0f );
					float2 n2 = MaliangSampleVolume3D( MaliangNoiseLUT, vP, 0.28f * ML_CFG_GLOBAL_TURBULENCE );

					float ErodeLo = 0.12f + Life * 0.46f + yNorm * 0.18f;
					float Lick = smoothstep( ErodeLo, ErodeLo + 0.26f, n2.x * 0.58f + n2.y * 0.42f );

					float SmokePhase = smoothstep( 0.36f, 0.78f, Life ) * ( 0.38f + 0.62f * IsSmokeLayer );
					float FirePhase = 1.0f - smoothstep( 0.44f, 0.82f, Life );
					float FireVis = saturate( TongueMask * ( 0.22f + 1.05f * Lick ) * LifeFade * FirePhase * ( 0.78f - 0.18f * IsSmokeLayer ) * ML_CFG_GLOBAL_OPACITY );
					float SmokeA = saturate( exp( -R2 * 2.1f ) * ( 1.0f - smoothstep( 0.22f, 0.96f, R ) ) * ( 0.32f + 0.68f * n2.y ) * LifeFade * SmokePhase * 0.52f * ML_CFG_GLOBAL_OPACITY );
					float OutAlpha = saturate( SmokeA + FireVis * 0.25f );
					clip( max( OutAlpha, FireVis ) - 0.010f );

					float Temp = saturate( ( 1.0f - Life * 0.86f ) * ( 0.68f + 0.44f * n2.x ) * ( 1.0f - yNorm * 0.42f ) );
					float3 FireCol = MaliangSampleBlackbody( lerp( 1020.0f, 3750.0f, pow( Temp, 1.25f ) ) );
					float HotCore = exp( -TR2 * 8.5f ) * saturate( 1.0f - Life * 1.45f ) * ( 1.0f - IsSmokeLayer * 0.65f );
					float3 RawRGB = lerp( FireCol * float3( 1.72f, 1.30f, 0.68f ), float3( 1.00f, 0.92f, 0.64f ) * 1.92f, saturate( HotCore * 0.68f ) ) * ( 1.26f + 0.52f * HotCore );
					float3 EmissiveRGB = MaliangToneGuard( RawRGB * ML_CFG_FLAME_INTENSITY * ML_CFG_GLOBAL_GLOW, 0.88f, 2.20f, 0.02f ) * FireVis;
					float3 SmokeRGB = lerp( float3( 0.055f, 0.036f, 0.030f ), float3( 0.22f, 0.072f, 0.024f ), saturate( FireVis * 0.65f ) );

					float DithF = MaliangApplyOpacity( 1.0f, Input.Position.xy, Input.InstanceIndex );
					float3 PremulRGB = ( EmissiveRGB + SmokeRGB * SmokeA ) * DithF;
					OutAlpha *= DithF;
					return MaliangPackOutput( float4( PremulRGB, OutAlpha ), float4( 1.0f, 1.0f, 1.0f, saturate( max( OutAlpha, FireVis ) * 8.0f ) ) );
				#elif defined( MALIANG_INK_WASH )
					float2 Centered = Input.Bitangent.xy;
					float R2 = dot( Centered, Centered );
					clip( 0.96f - R2 );
					float R = sqrt( R2 );

					float SeedU = Input.Normal.x;
					float SeedV = Input.Normal.y;
					float SeedZ = Input.Normal.z;
					float OpacityAnim = Input.UV2.x;
					float Life = Input.UV2.y;

					float2 uv1 = Centered * 0.42f + float2( SeedU, SeedV ) + T * float2( 0.032f, -0.024f ) * ML_CFG_MIST_SPEED;
					float2 c2 = MaliangSampleVolume3D( MaliangNoiseLUT, float3( uv1, T * 0.18f + SeedU * 6.0f ), 0.24f * ML_CFG_GLOBAL_TURBULENCE );
					float2 cFine = PdxTex2D( MaliangNoiseLUT, Centered * 1.45f + float2( SeedV, SeedZ ) + c2 * 0.22f ).rg;

					float Feibai = smoothstep( 0.18f, 0.82f, c2.x * 0.52f + c2.y * 0.30f + cFine.x * 0.18f );
					float RwInk = saturate( R + ( c2.x - 0.5f ) * 0.28f + ( c2.y - 0.5f ) * 0.18f );
					float InkRad = exp( -RwInk * RwInk * 2.55f ) * ( 1.0f - smoothstep( 0.16f, 0.90f, R ) );
					float ErodeLo = 0.14f + ( 1.0f - OpacityAnim ) * 0.34f + Life * 0.14f;
					float InkDens = smoothstep( ErodeLo, ErodeLo + 0.42f, Feibai * ( 0.72f + 0.45f * InkRad ) );
					float CapRim = smoothstep( 0.10f, 0.42f, InkDens ) * ( 1.0f - smoothstep( 0.42f, 0.85f, InkDens ) );

					float SoftBody = MaliangSoftBodyFade( Input.Tangent, 0.0f, ML_CFG_SDF_SOFTNESS ) * MaliangHeadAvoidFade( Input.Tangent, 0.0f, ML_CFG_SDF_SOFTNESS );
					float Alpha = saturate( InkDens * InkRad * OpacityAnim * SoftBody * 0.64f * ML_CFG_MIST_OPACITY * ML_CFG_GLOBAL_OPACITY );
					Alpha = MaliangApplyOpacity( Alpha, Input.Position.xy, Input.InstanceIndex );
					clip( Alpha - 0.010f );

					float3 PineInk = float3( 0.045f, 0.055f, 0.072f );
					float3 Azurite = float3( 0.085f, 0.220f, 0.310f );
					float3 Malachite = float3( 0.110f, 0.285f, 0.235f );
					float3 WashPaper = float3( 0.280f, 0.310f, 0.320f );
					float3 MineralCol = lerp( Azurite, Malachite, smoothstep( 0.35f, 0.75f, SeedZ ) );
					float3 InkRGB = lerp( WashPaper, PineInk, saturate( InkDens * 0.78f + CapRim * 0.45f ) );
					InkRGB = lerp( InkRGB, MineralCol, smoothstep( 0.28f, 0.78f, c2.y ) * 0.58f );
					float GoldVein = smoothstep( 0.76f, 0.94f, cFine.y * ( 0.65f + 0.35f * CapRim ) ) * step( 0.55f, SeedU );
					InkRGB = lerp( InkRGB, float3( 0.78f, 0.62f, 0.28f ), GoldVein * 0.42f );
					return MaliangPackOutput( float4( InkRGB, Alpha ), float4( 1.0f, 1.0f, 1.0f, saturate( Alpha * 6.0f ) ) );
				#else
					float2 Centered = Input.UV0 - float2( 0.5f, 0.5f );
					float R2 = dot( Centered, Centered ) * 4.0f;
					clip( 0.94f - R2 );
					float R = sqrt( R2 );

					float SeedU = Input.Normal.x;
					float SeedV = Input.Normal.y;
					float OpacityAnim = Input.UV2.x;

					float2 uv1 = Input.UV0 * 0.55f + float2( SeedU, SeedV ) + T * float2( 0.075f, 0.055f );
					float2 c2 = MaliangSampleVolume3D( MaliangNoiseLUT, float3( uv1, T * 0.38f + SeedU * 6.0f ), 0.18f );

					float Rw = saturate( R + ( c2.x - 0.5f ) * 0.34f + ( c2.y - 0.5f ) * 0.22f );
					#ifdef MALIANG_MIST_RADIAL_BOOST
						float PuffMask = exp( -Rw * Rw * 3.10f ) * ( 1.0f - smoothstep( 0.16f, 0.94f, R ) );
						float SoftBody = MaliangHeadAvoidFade( Input.Tangent, 1.0f, ML_CFG_SDF_SOFTNESS );
					#else
						float PuffMask = exp( -Rw * Rw * 3.55f ) * ( 1.0f - smoothstep( 0.10f, 0.88f, R ) );
						float SoftBody = MaliangSoftBodyFade( Input.Tangent, 1.0f, ML_CFG_SDF_SOFTNESS );
					#endif

					float4 C1 = PdxTex2D( DiffuseMap, uv1 + ( c2 - 0.5f ) * 0.14f );
					float CloudDens = saturate( C1.a * 0.44f + c2.x * 0.34f + c2.y * 0.32f );
					float ErodeLow = 0.18f + ( 1.0f - OpacityAnim ) * 0.38f;
					float ErodedDens = smoothstep( ErodeLow, ErodeLow + 0.48f, CloudDens );

					float3 PuffN = normalize( float3( Centered.x * 1.10f, -Centered.y * 1.25f, sqrt( saturate( 1.0f - R2 * 0.65f ) ) ) );
					float SunWrap = saturate( dot( PuffN, float3( 0.351f, 0.863f, 0.361f ) ) * 0.45f + 0.55f );
					float OptDepth = ErodedDens * ( 1.35f - 0.45f * SunWrap );
					float BeerPowder = 2.0f * exp( -OptDepth * 1.35f ) * ( 1.0f - exp( -OptDepth * 2.85f ) );
					float InvDens = saturate( 1.0f - ErodedDens );
					float SilverEdge = ( InvDens * sqrt( InvDens ) * 0.28f + BeerPowder * 0.34f ) * SunWrap;
					float3 LitCloud = C1.rgb * lerp( float3( 0.86f, 0.88f, 0.94f ), float3( 1.14f, 1.12f, 1.08f ), saturate( SunWrap * 0.55f + BeerPowder * 0.45f ) ) + float3( 1.00f, 0.98f, 0.92f ) * SilverEdge;

					#ifdef MALIANG_MIST_RADIAL_BOOST
						float AlphaMult = 0.18f * ML_CFG_GLOBAL_OPACITY;
						float Alpha = saturate( ErodedDens * PuffMask * OpacityAnim * SoftBody * AlphaMult );
						Alpha = MaliangApplyOpacity( Alpha, Input.Position.xy, Input.InstanceIndex );
						clip( Alpha - 0.008f );
						float3 FinalCloud = MaliangToneGuard( LitCloud * 1.12f * ML_CFG_GLOBAL_GLOW, 0.82f, 1.55f, 0.06f );
						return MaliangPackOutput( float4( FinalCloud, Alpha ), float4( 1.0f, 1.0f, 1.0f, saturate( Alpha * 8.0f ) ) );
					#else
						float AlphaMult = ML_CFG_MIST_OPACITY * 0.54f * ML_CFG_GLOBAL_OPACITY;
						float Alpha = saturate( ErodedDens * PuffMask * OpacityAnim * SoftBody * AlphaMult );
						Alpha = MaliangApplyOpacity( Alpha, Input.Position.xy, Input.InstanceIndex );
						clip( Alpha - 0.008f );
						float3 FinalCloud = MaliangToneGuard( LitCloud * 1.20f * ML_CFG_GLOBAL_GLOW, 0.82f, 1.50f, 0.06f );
						return MaliangPackOutput( float4( FinalCloud, Alpha ), float4( 1.0f, 1.0f, 1.0f, saturate( Alpha * 8.0f ) ) );
					#endif
				#endif
			}
		]]
	}

	MainCode PS_maliang_sprite
	{
		Input = "VS_OUTPUT_MALIANG"
		Output = "PS_MALIANG_OUT"
		Code
		[[
			PDX_MAIN
			{
				float T = MaliangTime();

				#ifdef MALIANG_CALLIGRAPHY
					float4 Tex = PdxTex2D( DiffuseMap, Input.UV0 );
					float Alpha = saturate( Tex.a * Input.UV2.x * 0.96f );
					Alpha = MaliangApplyOpacity( Alpha, Input.Position.xy, Input.InstanceIndex );
					clip( Alpha - 0.012f );

					float H1 = Input.Normal.x;
					float H2 = Input.Normal.y;
					float Pulse = Input.UV2.y;
					float2 ShimmerN = PdxTex2D( MaliangNoiseLUT, Input.UV0 * 3.5f + float2( H1 - T * 0.24f, H2 + T * 0.18f ) ).rg;
					float GoldSweep = smoothstep( 0.28f, 0.88f, sin( ( Input.UV0.x + Input.UV0.y ) * 16.0f - T * 2.8f + H1 * 12.0f ) * 0.5f + 0.5f );
					float3 InkCore = Tex.rgb * lerp( float3( 1.00f, 0.90f, 0.56f ), float3( 1.00f, 0.78f, 0.24f ), 0.36f ) * ( 1.06f + 0.40f * ShimmerN.r );
					float3 FinalRGB = MaliangToneGuard( lerp( InkCore, float3( 1.00f, 0.92f, 0.54f ), saturate( GoldSweep * 0.36f + Pulse * 0.16f ) ) * ( 1.30f + 0.30f * ShimmerN.g ), 0.85f, 1.85f, 0.08f );
					return MaliangPackOutput( float4( FinalRGB, Alpha ), float4( 1.0f, 1.0f, 1.0f, saturate( Alpha * 8.0f ) ) );
				#elif defined( MALIANG_MORPH_FIREFLY )
					float2 P = Input.Bitangent.xy;
					float PR = length( P );
					clip( 0.96f - PR );
					float2 qF = P * float2( 1.0f, 1.18f );
					float qR2 = dot( qF, qF );
					float BlinkVal = Input.UV2.y;
					float CoreF = exp( -qR2 * 15.5f );
					float MidF  = exp( -qR2 * 3.8f ) * 0.72f;
					float HaloF = exp( -qR2 * 1.55f ) * 0.28f * ( 1.0f - smoothstep( 0.24f, 0.96f, PR ) );
					float ShapeA = saturate( CoreF * 1.15f + MidF + HaloF );
					float Alpha = saturate( ShapeA * Input.UV2.x * 0.95f * ML_CFG_SPARK_OPACITY * ML_CFG_GLOBAL_OPACITY );
					Alpha = MaliangApplyOpacity( Alpha, Input.Position.xy, Input.InstanceIndex );
					clip( Alpha - 0.008f );
					float3 DimCol = float3( 0.32f, 0.80f, 0.24f );
					float3 MidCol = float3( 0.94f, 0.96f, 0.30f );
					float3 PeakCol = float3( 1.00f, 0.78f, 0.26f );
					float3 FlyCol = MaliangColorOverLife( saturate( ( BlinkVal * 0.78f + CoreF * 0.35f ) * ML_CFG_COLOR_LIFE_SHIFT ), DimCol, MidCol, PeakCol );
					FlyCol = lerp( FlyCol, float3( 1.00f, 0.99f, 0.82f ), saturate( CoreF * BlinkVal * 0.75f ) );
					float3 FinalRGB = MaliangToneGuard( FlyCol * ( 1.10f + 0.95f * BlinkVal ) * ML_CFG_GLOBAL_GLOW, 0.82f, 1.92f, 0.04f );
					return MaliangPackOutput( float4( FinalRGB, Alpha ), float4( 1.0f, 1.0f, 1.0f, saturate( Alpha * 8.0f ) ) );
				#else
					float2 P = Input.Bitangent.xy;
					float R2 = dot( P, P );
					clip( 0.96f - R2 );
					float R = sqrt( R2 );
					float3 H = Input.Normal;
					float Life = saturate( Input.UV2.y );

					float Core = exp( -R2 * 11.5f );
					float Halo = exp( -R2 * 2.5f ) * 0.52f;
					float ax = abs( P.x ); float ay = abs( P.y );
					float Glint = ( exp( -ax * 13.0f - ay * 2.4f ) + exp( -ay * 13.0f - ax * 2.4f ) ) * ( 0.36f + 0.28f * H.z );
					float ShapeA = saturate( ( Core * 1.12f + Halo + Glint ) * ( 1.0f - smoothstep( 0.16f, 0.96f, R ) ) );

					#ifdef MALIANG_EYE_SPARK
						float AlphaMult = 0.82f * ML_CFG_GLOBAL_OPACITY; float Boost = 1.54f * ML_CFG_GLOBAL_GLOW;
					#else
						float AlphaMult = ML_CFG_SPARK_OPACITY * ML_CFG_GLOBAL_OPACITY; float Boost = 1.48f * ML_CFG_GLOBAL_GLOW;
					#endif
					float Alpha = saturate( ShapeA * Input.UV2.x * AlphaMult );
					Alpha = MaliangApplyOpacity( Alpha, Input.Position.xy, Input.InstanceIndex );
					clip( Alpha - 0.008f );

					float3 SampleA = PdxTex2D( DiffuseMap, float2( 0.50f, 0.50f ) ).rgb;
					float3 SampleB = PdxTex2D( DiffuseMap, float2( 0.24f + H.x * 0.52f, 0.24f + H.y * 0.52f ) ).rgb;
					float3 RawCol = max( SampleA, SampleB );
					float Lum = dot( RawCol, float3( 0.2126f, 0.7152f, 0.0722f ) );
					float3 SatCol = saturate( lerp( vec3( Lum ), RawCol, 2.35f ) );
					float3 ThemeCol = max( SatCol, float3( 0.18f, 0.16f, 0.14f ) );

					float Scint = 0.82f + 0.34f * sin( T * ( 4.2f + 3.4f * H.z ) + H.x * 29.0f );
					float HotCore = saturate( Core * 0.52f + ( 1.0f - smoothstep( 0.03f, 0.30f, Life ) ) * 0.22f );
					float3 Col = lerp( ThemeCol, float3( 1.00f, 0.98f, 0.90f ), HotCore );
					return MaliangPackOutput( float4( MaliangToneGuard( Col * Boost * Scint, 0.82f, 1.95f, 0.05f ), Alpha ), float4( 1.0f, 1.0f, 1.0f, saturate( Alpha * 8.0f ) ) );
				#endif
			}
		]]
	}

	MainCode PS_maliang_comet
	{
		Input = "VS_OUTPUT_MALIANG"
		Output = "PS_MALIANG_OUT"
		Code
		[[
			PDX_MAIN
			{
				float2 C = ( Input.UV0 - float2( 0.5f, 0.5f ) ) * 2.0f;
				float R2 = dot( C, C );
				clip( 1.0f - R2 );
				float R = sqrt( R2 );

				float T = MaliangTime();
				float Cid = Input.Normal.y;
				float TailT = Input.UV2.y;
				float Seed1 = Input.Normal.x;
				float Twinkle = Input.Normal.z;
				float LifeFade = Input.UV2.x;
				float IsHead = 1.0f - smoothstep( 0.0f, 0.04f, TailT );

				float Core = exp( -R2 * lerp( 6.8f, 11.5f, IsHead ) );
				float Halo = exp( -R2 * lerp( 1.85f, 2.65f, IsHead ) ) * lerp( 0.48f, 0.58f, IsHead );
				float ax = abs( C.x ); float ay = abs( C.y );
				float StarRay = ( exp( -ax * 16.5f - ay * 1.45f ) + exp( -ay * 16.5f - ax * 1.45f ) ) * lerp( 0.28f, 1.25f, IsHead );
				float DiagRay = 0.0f;
				if ( IsHead > 0.01f )
				{
					float d1 = abs( C.x + C.y ); float d2 = abs( C.x - C.y );
					DiagRay = ( exp( -d1 * 15.0f - d2 * 2.4f ) + exp( -d2 * 15.0f - d1 * 2.4f ) ) * ( 0.62f * IsHead );
				}
				float SoftEdge = 1.0f - smoothstep( lerp( 0.34f, 0.08f, IsHead ), 1.0f, R );
				float Alpha = saturate( ( Core * 1.08f + Halo + ( StarRay + DiagRay ) * 0.78f ) * SoftEdge * LifeFade * lerp( 0.82f, 0.98f, IsHead ) );
				Alpha = MaliangApplyOpacity( Alpha, Input.Position.xy, Input.InstanceIndex );
				clip( Alpha - 0.008f );

				float SparkN = PdxTex2D( MaliangNoiseLUT, float2( Seed1 + T * 0.28f, TailT * 1.6f - T * 0.45f ) ).r;
				float3 RawCol = PdxTex2D( DiffuseMap, float2( frac( Cid * 0.73f + TailT * 0.48f ), frac( Seed1 * 0.81f + TailT * 0.38f ) ) ).rgb;
				float RawLum = dot( RawCol, float3( 0.2126f, 0.7152f, 0.0722f ) );
				float3 SatTex = saturate( lerp( vec3( RawLum ), RawCol, 2.90f ) );
				float3 SpecTint = MaliangSamplePrism( Cid * 1.618f + TailT * 0.28f );
				float Chroma = max( RawCol.r, max( RawCol.g, RawCol.b ) ) - min( RawCol.r, min( RawCol.g, RawCol.b ) );
				float3 ThemeCol = saturate( lerp( SatTex * SpecTint * 1.38f, SatTex * 1.16f, smoothstep( 0.08f, 0.28f, Chroma ) ) );

				float HotMask = saturate( Core * Core * ( 0.48f + 0.50f * IsHead ) + ( StarRay + DiagRay ) * 0.28f );
				float3 Prism = MaliangPrismRimFast( saturate( 1.0f - R * 0.72f ), ThemeCol, 0.34f * ( 0.35f + 0.65f * IsHead ) );
				float3 FinalRGB = MaliangToneGuard( ( lerp( ThemeCol, float3( 1.00f, 0.99f, 0.94f ), HotMask ) + Prism ) * lerp( 1.56f, 2.05f, IsHead ) * Twinkle * ( 0.86f + 0.34f * SparkN ), 0.85f, 2.10f, 0.10f );
				return MaliangPackOutput( float4( FinalRGB, Alpha ), float4( 1.0f, 1.0f, 1.0f, saturate( Alpha * 8.0f ) ) );
			}
		]]
	}

	MainCode PS_maliang_vortex
	{
		Input = "VS_OUTPUT_MALIANG"
		Output = "PS_MALIANG_OUT"
		Code
		[[
			PDX_MAIN
			{
				float2 C = ( Input.UV0 - float2( 0.5f, 0.5f ) ) * 2.0f;
				float R2 = dot( C, C );
				clip( 1.0f - R2 );
				float R = sqrt( R2 );

				float T = MaliangTime();
				float Seed1 = Input.Normal.x;
				float ArmIdx = Input.Normal.y;
				float Seed2 = Input.Normal.z;
				float LifeFade = Input.UV2.x;
				float Life = Input.UV2.y;

				float2 WispN = PdxTex2D( MaliangNoiseLUT, float2( Input.UV0.x * 1.45f - T * 0.35f + Seed1, Input.UV0.y * 1.45f + T * 0.25f + ArmIdx * 0.23f ) ).rg;
				float Shimmer = 0.78f + 0.34f * sin( T * ( 4.4f + 3.2f * Seed2 ) + Seed1 * 29.0f );

				int ShapeMode = ML_CFG_VORTEX_SHAPE_MODE;
				int SubKind = ShapeMode;
				if ( ShapeMode == 0 )
				{
					SubKind = ( Seed2 < 0.56f ) ? 1 : ( ( Seed2 < 0.86f ) ? 2 : 4 );
				}

				float Energy = 0.0f;
				float HotCore = 0.0f;
				float4 SpriteTex = float4( 1.0f, 1.0f, 1.0f, 1.0f );

				if ( SubKind == 1 )
				{
					float OrbCore = exp( -R2 * 8.2f );
					float OrbHalo = exp( -R2 * 2.45f ) * 0.42f;
					float ax = abs( C.x ); float ay = abs( C.y );
					float RaySharp = lerp( 8.0f, 18.0f, saturate( ML_CFG_VORTEX_STAR_SHARPNESS ) );
					float StarRay = ( exp( -ax * RaySharp - ay * 2.6f ) + exp( -ay * RaySharp - ax * 2.6f ) ) * ( 0.58f * ML_CFG_VORTEX_STAR_SHARPNESS );
					float SoftEdge = 1.0f - smoothstep( 0.22f, 0.92f, R );
					Energy = saturate( ( OrbCore * 0.96f + OrbHalo + StarRay ) * SoftEdge );
					HotCore = saturate( OrbCore * 0.65f + StarRay * 0.38f );
				}
				else if ( SubKind == 2 )
				{
					float SoftExp = lerp( 2.25f, 3.65f, saturate( ML_CFG_VORTEX_PUFF_SOFTNESS ) );
					float PuffM = exp( -R2 * SoftExp ) * ( 1.0f - smoothstep( 0.20f, 0.90f, R ) );
					float2 c2 = MaliangSampleVolume3D( MaliangNoiseLUT, float3( Input.UV0 * 0.85f + float2( Seed1, Seed2 ) + T * 0.08f, T * 0.45f + Seed1 * 4.0f ), 0.18f );
					float CloudD = smoothstep( 0.24f, 0.80f, c2.x * 0.58f + c2.y * 0.42f );
					Energy = saturate( PuffM * ( 0.24f + 0.68f * CloudD ) * 0.46f );
					HotCore = saturate( CloudD * PuffM * 0.40f );
				}
				else if ( SubKind == 3 )
				{
					SpriteTex = PdxTex2D( DiffuseMap, Input.UV0 );
					Energy = saturate( SpriteTex.a * ( 1.0f - smoothstep( 0.30f, 0.92f, R ) ) );
					HotCore = saturate( SpriteTex.a * 0.40f );
				}
				else
				{
					float HeadT = saturate( C.x * 0.5f + 0.5f );
					float TaperW = lerp( 0.28f, 0.92f, pow( HeadT, 0.48f ) ) * ( 1.0f - smoothstep( 0.56f, 0.94f, HeadT ) );
					float dy = abs( C.y ) / max( TaperW, 0.10f );
					float ArcCore = exp( -dy * dy * 2.15f ) * smoothstep( 0.04f, 0.36f, HeadT ) * ( 1.0f - smoothstep( 0.70f, 0.94f, HeadT ) );
					float ArcHalo = exp( -dy * dy * 0.95f ) * exp( -( C.x - 0.14f ) * ( C.x - 0.14f ) * 1.60f ) * ( 1.0f - smoothstep( 0.25f, 0.92f, R ) );
					Energy = saturate( ArcCore * ( 0.62f + 0.38f * WispN.r ) + ArcHalo * 0.42f );
					HotCore = saturate( ArcCore * 0.50f );
				}

				float Alpha = saturate( Energy * LifeFade * ( ML_CFG_VORTEX_ALPHA * 0.64f ) * ML_CFG_GLOBAL_OPACITY );
				Alpha = MaliangApplyOpacity( Alpha, Input.Position.xy, Input.InstanceIndex );
				clip( Alpha - 0.008f );

				#ifdef MALIANG_VORTEX_TAIJI
					float IsYang = step( 0.45f, frac( ArmIdx * 0.5f + 0.01f ) );
					float3 YangCol = lerp( float3( 0.98f, 0.68f, 0.14f ), float3( 1.00f, 0.92f, 0.64f ), HotCore );
					float3 YinCol  = lerp( float3( 0.28f, 0.12f, 0.96f ), float3( 0.52f, 0.72f, 1.00f ), HotCore );
					float3 BaseCol = lerp( YangCol, YinCol, IsYang );
				#else
					float3 TexCol = ( SubKind == 3 ) ? SpriteTex.rgb : PdxTex2D( DiffuseMap, float2( frac( ArmIdx * 0.19f + Seed1 * 0.55f ), frac( Seed2 + Life * 0.40f ) ) ).rgb;
					float Lum = dot( TexCol, float3( 0.2126f, 0.7152f, 0.0722f ) );
					float3 SatCol = saturate( lerp( vec3( Lum ), TexCol, 2.55f ) * 1.18f );
					float3 BaseCol = lerp( SatCol, float3( 0.88f, 0.98f, 0.94f ), HotCore * 0.70f );
				#endif

				float3 Prism = MaliangPrismRimFast( saturate( 1.0f - R * 0.75f ), BaseCol, 0.24f );
				float3 FinalRGB = MaliangToneGuard( ( BaseCol * ( 1.18f + 0.38f * HotCore ) + Prism ) * Shimmer * ML_CFG_GLOBAL_GLOW, 0.75f, 1.65f, 0.04f );
				return MaliangPackOutput( float4( FinalRGB, Alpha ), float4( 1.0f, 1.0f, 1.0f, saturate( Alpha * 8.0f ) ) );
			}
		]]
	}
}
